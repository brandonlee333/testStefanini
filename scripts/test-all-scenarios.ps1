# End-to-end test scenarios for Product Integration Kata.
$ErrorActionPreference = "Continue"

$BaseUrl = "http://localhost:7800"
$Endpoint = "$BaseUrl/product-requests"
$LogFile = "C:\Users\TERMINATOR3\kafka-local\logs\processed_events.log"
$Results = @()

function Invoke-ProductRequest {
    param(
        [string]$Name,
        [hashtable]$Body,
        [string]$CorrelationId = "",
        [int[]]$ExpectedStatus = @(202)
    )

    $headers = @{
        "Content-Type" = "application/json"
    }

    if ($CorrelationId -ne "") {
        $headers["X-Correlation-Id"] = $CorrelationId
    }

    $jsonBody = $Body | ConvertTo-Json -Compress

    Write-Host ""
    Write-Host "=== Scenario: $Name ===" -ForegroundColor Cyan
    Write-Host "POST $Endpoint"
    Write-Host "Body: $jsonBody"

    try {
        $response = Invoke-WebRequest -Uri $Endpoint -Method POST -Headers $headers -Body $jsonBody -UseBasicParsing
        $statusCode = [int]$response.StatusCode
        $content = $response.Content
    } catch {
        if ($_.Exception.Response) {
            $statusCode = [int]$_.Exception.Response.StatusCode.value__
            $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
            $content = $reader.ReadToEnd()
            $reader.Close()
        } else {
            $statusCode = 0
            $content = $_.Exception.Message
        }
    }

    $pass = $ExpectedStatus -contains $statusCode
    $color = if ($pass) { "Green" } else { "Red" }
    Write-Host "Status: $statusCode" -ForegroundColor $color
    Write-Host "Response: $content"

    return [PSCustomObject]@{
        Scenario = $Name
        StatusCode = $statusCode
        Expected = ($ExpectedStatus -join ",")
        Pass = $pass
        Response = $content
    }
}

Write-Host "Product Integration Kata - Test Runner" -ForegroundColor Yellow
Write-Host "Base URL: $BaseUrl"

# Optional pre-check: Kafka verification script
$verifyScript = Join-Path $PSScriptRoot "verify-kafka.ps1"
if (Test-Path $verifyScript) {
    Write-Host ""
    Write-Host "Running Kafka verification..." -ForegroundColor Cyan
    & $verifyScript
}

$Results += Invoke-ProductRequest -Name "AHORROS success" -CorrelationId "kata-ahorros-001" -Body @{
    tipoProducto = "AHORROS"
    numeroDocumento = "12345678"
    nombreCliente = "Juan Perez"
    correo = "juan@email.com"
} -ExpectedStatus @(202)

Start-Sleep -Seconds 2

$Results += Invoke-ProductRequest -Name "CORRIENTE success" -CorrelationId "kata-corriente-001" -Body @{
    tipoProducto = "CORRIENTE"
    numeroDocumento = "87654321"
    nombreCliente = "Maria Lopez"
    correo = "maria@email.com"
} -ExpectedStatus @(202)

Start-Sleep -Seconds 2

$Results += Invoke-ProductRequest -Name "CDT success" -CorrelationId "kata-cdt-001" -Body @{
    tipoProducto = "CDT"
    numeroDocumento = "11223344"
    nombreCliente = "Carlos Ruiz"
    correo = "carlos@email.com"
} -ExpectedStatus @(202)

Start-Sleep -Seconds 2

$Results += Invoke-ProductRequest -Name "Validation failure" -CorrelationId "kata-validation-001" -Body @{
    tipoProducto = "INVALIDO"
    numeroDocumento = "123"
    nombreCliente = "Test User"
    correo = "bad-email"
} -ExpectedStatus @(400, 422, 500)

Start-Sleep -Seconds 2

$Results += Invoke-ProductRequest -Name "Legacy failure" -CorrelationId "kata-legacy-fail-001" -Body @{
    tipoProducto = "AHORROS"
    numeroDocumento = "99999999"
    nombreCliente = "Error Test"
    correo = "error@email.com"
} -ExpectedStatus @(202, 400, 500, 502, 503)

Write-Host ""
Write-Host "Waiting for consumer evidence..." -ForegroundColor Cyan
Start-Sleep -Seconds 4

Write-Host ""
Write-Host "=== Consumer evidence log ===" -ForegroundColor Cyan
if (Test-Path $LogFile) {
    $logLines = Get-Content $LogFile -Tail 10
    if ($logLines) {
        $logLines | ForEach-Object { Write-Host $_ }
    } else {
        Write-Host "Log file exists but is empty: $LogFile" -ForegroundColor Yellow
    }
} else {
    Write-Host "Log file not found: $LogFile" -ForegroundColor Yellow
    Write-Host "Deploy ProductEventConsumerApp and run success scenarios again." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== Summary ===" -ForegroundColor Yellow
$Results | Format-Table Scenario, StatusCode, Expected, Pass -AutoSize

$failed = @($Results | Where-Object { -not $_.Pass })
if ($failed.Count -eq 0) {
    Write-Host "All API scenarios returned expected status codes." -ForegroundColor Green
    exit 0
}

Write-Host "$($failed.Count) scenario(s) failed status check." -ForegroundColor Red
Write-Host "If all requests fail with connection errors, deploy ACE flows first." -ForegroundColor Yellow
exit 1
