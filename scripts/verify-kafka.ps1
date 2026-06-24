# Verifies Kafka container health and required topics.
$ErrorActionPreference = "Stop"

$ContainerName = "kafka-local"
$BootstrapServer = "localhost:9092"
$RequiredTopics = @("product-events", "product-events.dlq")

Write-Host "Verifying Kafka environment..." -ForegroundColor Cyan

$container = docker ps --filter "name=$ContainerName" --format "{{.Names}}"
if (-not $container) {
    Write-Host "[FAIL] Container '$ContainerName' is not running." -ForegroundColor Red
    Write-Host "       Run: cd C:\Users\TERMINATOR3\kafka-local && docker compose up -d"
    exit 1
}
Write-Host "[OK] Container running: $ContainerName" -ForegroundColor Green

$topicsRaw = docker exec $ContainerName /opt/kafka/bin/kafka-topics.sh `
    --list --bootstrap-server $BootstrapServer 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "[FAIL] Cannot list topics from Kafka." -ForegroundColor Red
    Write-Host $topicsRaw
    exit 1
}

$topics = $topicsRaw -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ }
$missing = @()
foreach ($required in $RequiredTopics) {
    if ($topics -contains $required) {
        Write-Host "[OK] Topic found: $required" -ForegroundColor Green
    } else {
        Write-Host "[FAIL] Missing topic: $required" -ForegroundColor Red
        $missing += $required
    }
}

if ($missing.Count -gt 0) {
    Write-Host ""
    Write-Host "Run .\scripts\create-topics.ps1 to create missing topics." -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "Kafka verification completed successfully." -ForegroundColor Green
