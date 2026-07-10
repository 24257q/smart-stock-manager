# Recommended launcher on Windows — avoids Chrome CanvasKit/font CDN issues.
Set-Location $PSScriptRoot
flutter pub get

$args = @("run", "-d", "windows")
if (Test-Path "maps_secrets.json") {
    $args += @("--dart-define-from-file=maps_secrets.json")
}

flutter @args
