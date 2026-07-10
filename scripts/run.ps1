# Smart Stock Manager - Windows run helper
# Usage: powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1

param(
    [ValidateSet("all", "db", "backend", "flutter", "check")]
    [string]$Target = "all",
    [ValidateSet("chrome", "windows")]
    [string]$Device = "windows"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot

function Write-Step($Message) {
    Write-Host ""
    Write-Host ">> $Message" -ForegroundColor Cyan
}

function Write-Ok($Message) {
    Write-Host "   OK: $Message" -ForegroundColor Green
}

function Write-Fail($Message) {
    Write-Host "   FAIL: $Message" -ForegroundColor Red
}

function Resolve-MvnPath {
    $mvn = Get-Command mvn -ErrorAction SilentlyContinue
    if ($mvn) { return $mvn.Source }

    $patterns = @(
        "$env:ProgramFiles\JetBrains\IntelliJ IDEA*\plugins\maven\lib\maven3\bin\mvn.cmd",
        "${env:ProgramFiles(x86)}\JetBrains\IntelliJ IDEA*\plugins\maven\lib\maven3\bin\mvn.cmd"
    )
    foreach ($pattern in $patterns) {
        $found = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    return $null
}

function Test-DockerRunning {
    docker info 2>$null | Out-Null
    return $LASTEXITCODE -eq 0
}

function Test-PortOpen($Port) {
    try {
        $conn = New-Object System.Net.Sockets.TcpClient
        $conn.Connect("127.0.0.1", $Port)
        $conn.Close()
        return $true
    } catch {
        return $false
    }
}

function Start-Database {
    Write-Step "Starting PostgreSQL (Docker port 5433)"
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        throw "Docker is not installed. Install Docker Desktop first."
    }
    if (-not (Test-DockerRunning)) {
        throw "Docker Desktop is not running. Start Docker Desktop and retry."
    }

    Push-Location $Root
    try {
        $existing = docker ps -a --filter "name=stockmanager-postgres" --format "{{.Names}}" 2>$null
        $running = docker ps --filter "name=stockmanager-postgres" --format "{{.Names}}" 2>$null
        if ($existing -and -not $running) {
            Write-Host "   Removing stopped stockmanager-postgres container..." -ForegroundColor DarkYellow
            docker rm -f stockmanager-postgres | Out-Null
        }

        docker compose up -d 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "docker compose up failed. Run: docker logs stockmanager-postgres"
        }

        $ready = $false
        for ($i = 0; $i -lt 20; $i++) {
            docker exec stockmanager-postgres pg_isready -U stockmanager -d stockmanager 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $ready = $true; break }
            Start-Sleep -Seconds 2
        }
        if (-not $ready) {
            throw "PostgreSQL did not become ready. Run: docker logs stockmanager-postgres"
        }
        Write-Ok "PostgreSQL ready on localhost:5433"
    } finally {
        Pop-Location
    }
}

function Import-DotEnvFile($EnvPath) {
    if (-not (Test-Path $EnvPath)) { return }
    Get-Content $EnvPath | ForEach-Object {
        $line = $_.Trim()
        if ($line -eq "" -or $line.StartsWith("#")) { return }
        $eq = $line.IndexOf("=")
        if ($eq -lt 1) { return }
        $name = $line.Substring(0, $eq).Trim()
        $value = $line.Substring($eq + 1).Trim()
        [Environment]::SetEnvironmentVariable($name, $value, "Process")
    }
}

function Start-Backend {
    Write-Step "Starting backend (http://localhost:8080)"
    $mvn = Resolve-MvnPath
    if (-not $mvn) {
        throw "Maven (mvn) not found. Add Maven to PATH or use IntelliJ bundled Maven."
    }

    if (Test-PortOpen 8080) {
        Write-Host "   Port 8080 already in use - backend may already be running." -ForegroundColor DarkYellow
        Write-Ok "Backend already up at http://localhost:8080"
        return
    }

    $envFile = Join-Path $Root "backend\.env"
    $envLoadSnippet = ""
    if (Test-Path $envFile) {
        Write-Ok "Loading mail config from backend\.env"
        $envLoadSnippet = @"
Import-DotEnvFile '$envFile'
function Import-DotEnvFile(`$EnvPath) {
    if (-not (Test-Path `$EnvPath)) { return }
    Get-Content `$EnvPath | ForEach-Object {
        `$line = `$_.Trim()
        if (`$line -eq '' -or `$line.StartsWith('#')) { return }
        `$eq = `$line.IndexOf('=')
        if (`$eq -lt 1) { return }
        `$name = `$line.Substring(0, `$eq).Trim()
        `$value = `$line.Substring(`$eq + 1).Trim()
        [Environment]::SetEnvironmentVariable(`$name, `$value, 'Process')
    }
}
"@
    }

    $backendCmd = @"
$envLoadSnippet
Set-Location '$Root\backend'
Write-Host 'Backend -> http://localhost:8080' -ForegroundColor Cyan
& '$mvn' spring-boot:run
"@
    Start-Process powershell -ArgumentList @("-NoExit", "-Command", $backendCmd)
    Write-Ok "Backend starting in new window - wait for Started StockManagerApplication"
}

function Start-FlutterApp {
    Write-Step "Starting Flutter app ($Device)"
    if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
        throw "Flutter SDK not found. Add flutter\bin to PATH."
    }

    if ($Device -eq "windows") {
        Write-Host "   Tip: If build fails with atlstr.h, use -Device chrome" -ForegroundColor DarkYellow
    }

    if (-not (Test-PortOpen 8080)) {
        Write-Host "   Warning: Backend not on port 8080. Start backend first." -ForegroundColor DarkYellow
    }

    Push-Location "$Root\mobile"
    try {
        flutter pub get
        if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed" }

        $flutterArgs = @("run", "-d", $Device, "--no-web-resources-cdn")
        if ($Device -eq "chrome") {
            $flutterArgs += @("--wasm", "--no-wasm-dry-run")
        }
        $secretsFile = Join-Path (Get-Location) "maps_secrets.json"
        if (Test-Path $secretsFile) {
            $flutterArgs += @("--dart-define-from-file=maps_secrets.json")
        }

        flutter @flutterArgs
    } finally {
        Pop-Location
    }
}

function Invoke-EnvironmentCheck {
    Write-Host ""
    Write-Host "=== Smart Stock Manager - Environment Check ===" -ForegroundColor Cyan

    if (Get-Command docker -ErrorAction SilentlyContinue) {
        if (Test-DockerRunning) {
            Write-Ok "Docker Desktop is running"
        } else {
            Write-Fail "Docker Desktop is NOT running"
        }
    } else {
        Write-Fail "Docker not installed"
    }

    if (Test-PortOpen 5433) {
        Write-Ok "PostgreSQL reachable on port 5433"
    } else {
        Write-Fail "PostgreSQL NOT on port 5433 - run: docker compose up -d"
    }

    if (Test-PortOpen 8080) {
        Write-Ok "Backend reachable on port 8080"
    } else {
        Write-Fail "Backend NOT on port 8080 - run backend with mvn spring-boot:run"
    }

    $mvn = Resolve-MvnPath
    if ($mvn) {
        Write-Ok "Maven found: $mvn"
    } else {
        Write-Fail "Maven not found"
    }

    if (Get-Command flutter -ErrorAction SilentlyContinue) {
        Write-Ok "Flutter found"
    } else {
        Write-Fail "Flutter not found in PATH"
    }

    Write-Host ""
    Write-Host "Quick start:" -ForegroundColor Yellow
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1 -Target db"
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1 -Target backend"
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1 -Target flutter -Device chrome"
    Write-Host ""
}

Write-Host ""
Write-Host "=== Smart Stock Manager ===" -ForegroundColor Cyan

if ($Target -eq "check") {
    Invoke-EnvironmentCheck
    exit 0
}

try {
    if ($Target -in @("all", "db", "backend")) {
        Start-Database
    }
    if ($Target -in @("all", "backend")) {
        Start-Backend
        if ($Target -eq "all") {
            Write-Host ""
            Write-Host "   Waiting 12s for backend..." -ForegroundColor DarkGray
            Start-Sleep -Seconds 12
        }
    }
    if ($Target -in @("all", "flutter")) {
        Start-FlutterApp
    }
    if ($Target -eq "db") {
        Write-Host ""
        Write-Host "Next steps:" -ForegroundColor Yellow
        Write-Host "  powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1 -Target backend"
        Write-Host "  powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1 -Target flutter -Device chrome"
    }
} catch {
    Write-Fail $_.Exception.Message
    Write-Host ""
    Write-Host "Run diagnostics: powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1 -Target check" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "Swagger: http://localhost:8080/swagger-ui.html" -ForegroundColor DarkGray
Write-Host "Login: use Creer une entreprise to register" -ForegroundColor DarkGray
Write-Host ""
