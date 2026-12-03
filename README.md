# iCab: Ride-Booking Demo

[![Backend CI](https://github.com/samasirpaul/icab-backend/actions/workflows/ci.yml/badge.svg)](https://github.com/samasirpaul/icab-backend/actions/workflows/ci.yml)
[![Frontend CI](https://github.com/samasirpaul/icab-frontend/actions/workflows/ci.yml/badge.svg)](https://github.com/samasirpaul/icab-frontend/actions/workflows/ci.yml)

A full-stack cab-booking demo. A passenger picks a pickup and drop-off point on a map, the system assigns the nearest available driver, and the trip is tracked live as the car moves.

![Passenger screen](docs/passenger.png)

## Repositories

| Repo | Purpose |
|------|---------|
| [icab-backend](https://github.com/samasirpaul/icab-backend) | Spring Boot REST + WebSocket API |
| [icab-frontend](https://github.com/samasirpaul/icab-frontend) | Angular passenger and ops UI |
| [icab-deploy](https://github.com/samasirpaul/icab-deploy) | Docker Compose setup and demo data seed script (this repo) |

## Tech stack

- **Backend:** Java 17, Spring Boot, Spring MVC, Spring Data JPA / Hibernate, Bean Validation, WebSocket (STOMP), PostgreSQL 16, Maven
- **Frontend:** Angular, TypeScript, Bootstrap, Leaflet
- **Testing:** JUnit 5, Mockito, AssertJ, H2 (in-memory, tests only)
- **DevOps:** Docker, Docker Compose, GitHub Actions

## Architecture

```mermaid
flowchart LR
  Browser["Angular app<br/>(Leaflet map)"] -- "REST /api" --> API["Spring Boot API"]
  Browser <-- "STOMP /ws" --> API
  API --> DB[("PostgreSQL 16<br/>persistent volume")]
```

The browser calls the REST API for actions such as booking a ride and receives live driver positions and ride updates over a STOMP WebSocket. Data is stored in PostgreSQL.

## Quick start

Prerequisites: Docker Desktop. Clone the three repos so that the build paths in `docker-compose.yml` resolve (`../icab-backend` and `../../icab-frontend` relative to this repo).

Create your local environment file (it is git-ignored):

```powershell
copy .env.example .env
```

Edit `.env` and set `DB_PASSWORD` to a password of your choice, then start everything:

```powershell
docker compose up --build
```

Once the containers are up, load the demo data (passenger Sam and four drivers) once:

```powershell
.\seed.ps1
```

Open **http://localhost:4200**. The API runs on `http://localhost:8080`.

Data is stored in PostgreSQL on the named Docker volume `icab_pgdata`, so it survives `docker compose down` and restarts. To wipe the database and start clean, run `docker compose down -v`.

### Configuration

| Variable | Used by | Purpose |
|----------|---------|---------|
| `DB_PASSWORD` | `.env` | Password for the PostgreSQL `postgres` user |
| `DB_URL` | backend | JDBC URL (set to `jdbc:postgresql://db:5432/icab` in Compose) |
| `DB_USERNAME` | backend | Database user (`postgres`) |

## How a ride works

1. The passenger picks pickup and drop-off points on the map and requests a ride.
2. The service picks the nearest `AVAILABLE` driver and marks the driver `ON_TRIP`.
3. The driver moves to the pickup point, then the ride is started (`ASSIGNED` to `IN_PROGRESS`).
4. On completion the driver is moved to the drop-off point and set back to `AVAILABLE`.

Ride statuses: `REQUESTED`, `ASSIGNED`, `IN_PROGRESS`, `COMPLETED`.

If no driver is available, the API returns `409 Conflict` and nothing is saved.

## API

| Method | Path | Description |
|--------|------|-------------|
| POST | `/api/drivers` | Create a driver |
| GET | `/api/drivers` | List drivers and their positions |
| POST | `/api/passengers` | Create a passenger |
| POST | `/api/rides` | Request a ride (assigns nearest driver) |
| POST | `/api/rides/{id}/start` | Start an assigned ride |
| POST | `/api/rides/{id}/complete` | Complete a ride and free the driver |
| GET | `/api/rides` | List rides |

**WebSocket:** STOMP endpoint `/ws`, broker prefix `/topic`, application prefix `/app`.

Example request:

```powershell
Invoke-RestMethod -Method Post -Uri http://localhost:8080/api/rides `
  -ContentType "application/json" `
  -Body '{"passengerId":1,"pickupLat":25.1972,"pickupLng":55.2744,"dropLat":25.2532,"dropLng":55.3657}'
```

## Validation and error handling

- Request bodies are validated with Bean Validation: all fields are required, latitude must be -90 to 90, longitude -180 to 180.
- A global exception handler returns a consistent JSON error body (`status`, `message`):
  - `400` for validation errors, malformed JSON and type mismatches
  - `404` for unknown resources or routes
  - `409` for no available driver or an invalid ride state
  - `500` for unexpected errors, with details logged but not exposed

## Security

- WebSocket origins are restricted (`app.allowed-origins`, defaulting to localhost) instead of `*`.
- Responses include `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy` and a restrictive `Content-Security-Policy`. API responses are sent with `Cache-Control: no-store`.
- No REST CORS is enabled. The browser reaches the API through the same origin (dev proxy / nginx).
- The database password is read from environment variables and is not stored in the repository.

## Testing and CI

```powershell
cd icab-backend
.\mvnw.cmd test
```

There are 9 tests: 8 service-layer unit tests for the ride logic (nearest-driver selection, no-driver, unknown passenger, invalid state, completion) using Mockito and AssertJ, and one Spring context test. Tests run against in-memory H2 through `src/test/resources/application.properties`, so they need no database. GitHub Actions builds and tests the backend and builds the frontend on every push and pull request.

## Screenshots

| Passenger | Rides | Ops |
|-----------|-------|-----|
| ![Passenger](docs/passenger.png) | ![Rides](docs/rides.png) | ![Ops](docs/ops.png) |

## Known limitations and next steps

- Hibernate manages the schema with `ddl-auto=update`. A real deployment would use migrations such as Flyway.
- There is no authentication or authorization yet. Spring Security with JWT would be the next layer.
- Routes are straight lines. Real-road routing (for example OSRM) is planned as an optional addition.
- Driver movement is simulated.