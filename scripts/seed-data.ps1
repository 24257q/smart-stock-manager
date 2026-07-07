# Seed demo inventory data into PostgreSQL
# Usage: powershell -ExecutionPolicy Bypass -File .\scripts\seed-data.ps1

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$SqlFile = Join-Path $Root "scripts\seed-demo-data.sql"

Write-Host "Seeding demo data into stockmanager database..." -ForegroundColor Cyan

docker info 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Docker is not running. Start Docker Desktop first."
}

$running = docker ps --filter "name=stockmanager-postgres" --format "{{.Names}}" 2>$null
if (-not $running) {
    Write-Host "Starting PostgreSQL container..." -ForegroundColor Yellow
    Push-Location $Root
    docker compose up -d | Out-Null
    Pop-Location
    Start-Sleep -Seconds 3
}

Get-Content $SqlFile | docker exec -i stockmanager-postgres psql -U stockmanager -d stockmanager -v ON_ERROR_STOP=1
if ($LASTEXITCODE -ne 0) {
    throw "Seed script failed."
}

Write-Host ""
Write-Host "Done! Seeded categories, products, stocks, and 90 days of movements for company_id=1." -ForegroundColor Green
Write-Host "Login: sidiboukhari@gmail.com (COMPANY_ADMIN)" -ForegroundColor DarkGray
Write-Host "Restart backend if running to refresh caches." -ForegroundColor DarkGray
