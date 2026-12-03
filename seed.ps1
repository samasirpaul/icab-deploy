$base = "http://localhost:8080/api"

$existing = @(Invoke-RestMethod -Uri "$base/drivers")
if ($existing.Count -gt 0) {
  Write-Host "Data already present ($($existing.Count) drivers). Skipping seed."
  exit 0
}

Invoke-RestMethod -Method Post -Uri "$base/passengers" -ContentType "application/json" -Body '{"name":"Sam"}'

$drivers = @(
  @{ name = "Ravi";  latitude = 25.1865; longitude = 55.2625; status = "AVAILABLE" },
  @{ name = "Arun";  latitude = 25.2048; longitude = 55.2708; status = "AVAILABLE" },
  @{ name = "Kumar"; latitude = 25.0805; longitude = 55.1403; status = "AVAILABLE" },
  @{ name = "Meena"; latitude = 25.2285; longitude = 55.3273; status = "AVAILABLE" }
)
foreach ($d in $drivers) {
  Invoke-RestMethod -Method Post -Uri "$base/drivers" -ContentType "application/json" -Body ($d | ConvertTo-Json)
}