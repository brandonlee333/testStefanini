# Renders Mermaid diagram sources to PNG images for documentation.
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DiagramsDir = Join-Path $ProjectRoot "docs\diagrams"
$ImagesDir = Join-Path $ProjectRoot "docs\images"

$Diagrams = @(
    @{ Input = "architecture-high-level.mmd"; Output = "architecture-high-level.png"; Width = 1200 },
    @{ Input = "deployment-topology.mmd"; Output = "deployment-topology.png"; Width = 1000 },
    @{ Input = "sequence-happy-path.mmd"; Output = "sequence-happy-path.png"; Width = 1000 },
    @{ Input = "sequence-validation-error.mmd"; Output = "sequence-validation-error.png"; Width = 900 },
    @{ Input = "sequence-legacy-failure-dlq.mmd"; Output = "sequence-legacy-failure-dlq.png"; Width = 1000 },
    @{ Input = "sequence-correlation-id.mmd"; Output = "sequence-correlation-id.png"; Width = 1000 }
)

function Test-NodeAvailable {
    $nodeVersion = Get-Command node -ErrorAction SilentlyContinue
    if (-not $nodeVersion) {
        throw "Node.js is required. Install Node.js and run this script again."
    }
}

Test-NodeAvailable

if (-not (Test-Path $DiagramsDir)) {
    throw "Diagrams directory not found: $DiagramsDir"
}

New-Item -ItemType Directory -Force -Path $ImagesDir | Out-Null

Write-Host "Rendering Mermaid diagrams to PNG..." -ForegroundColor Cyan
Write-Host "Source: $DiagramsDir" -ForegroundColor DarkGray
Write-Host "Output: $ImagesDir" -ForegroundColor DarkGray
Write-Host ""

foreach ($diagram in $Diagrams) {
    $inputPath = Join-Path $DiagramsDir $diagram.Input
    $outputPath = Join-Path $ImagesDir $diagram.Output

    if (-not (Test-Path $inputPath)) {
        throw "Missing diagram source: $inputPath"
    }

    Write-Host "[RENDER] $($diagram.Input) -> $($diagram.Output)" -ForegroundColor Yellow

    npx -y @mermaid-js/mermaid-cli `
        -i $inputPath `
        -o $outputPath `
        -b white `
        -w $diagram.Width | Out-Null

    if (-not (Test-Path $outputPath)) {
        throw "Failed to generate: $outputPath"
    }

    Write-Host "[OK] $outputPath" -ForegroundColor Green
}

Write-Host ""
Write-Host "All diagrams rendered successfully." -ForegroundColor Cyan
Get-ChildItem $ImagesDir -Filter "*.png" | ForEach-Object {
    Write-Host "  - $($_.Name)" -ForegroundColor DarkGray
}
