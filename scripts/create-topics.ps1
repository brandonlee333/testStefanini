# Creates Kafka topics required by the product integration kata.
$ErrorActionPreference = "Stop"

$ContainerName = "kafka-local"
$BootstrapServer = "localhost:9092"
$Topics = @(
    @{ Name = "product-events"; Partitions = 1; Replication = 1 },
    @{ Name = "product-events.dlq"; Partitions = 1; Replication = 1 }
)

function Test-KafkaContainer {
    $container = docker ps --filter "name=$ContainerName" --format "{{.Names}}"
    if (-not $container) {
        throw "Container '$ContainerName' is not running. Run: docker compose up -d"
    }
}

function New-KafkaTopic {
    param(
        [string]$TopicName,
        [int]$Partitions,
        [int]$ReplicationFactor
    )

    $existing = docker exec $ContainerName /opt/kafka/bin/kafka-topics.sh `
        --list --bootstrap-server $BootstrapServer 2>$null

    if ($existing -match "(?m)^$([regex]::Escape($TopicName))$") {
        Write-Host "[SKIP] Topic already exists: $TopicName" -ForegroundColor Yellow
        return
    }

    docker exec $ContainerName /opt/kafka/bin/kafka-topics.sh `
        --create `
        --topic $TopicName `
        --bootstrap-server $BootstrapServer `
        --partitions $Partitions `
        --replication-factor $ReplicationFactor | Out-Null

    Write-Host "[OK] Topic created: $TopicName" -ForegroundColor Green
}

Write-Host "Creating Kafka topics..." -ForegroundColor Cyan
Test-KafkaContainer

foreach ($topic in $Topics) {
    New-KafkaTopic -TopicName $topic.Name -Partitions $topic.Partitions -ReplicationFactor $topic.Replication
}

Write-Host ""
Write-Host "Current topics:" -ForegroundColor Cyan
docker exec $ContainerName /opt/kafka/bin/kafka-topics.sh --list --bootstrap-server $BootstrapServer
