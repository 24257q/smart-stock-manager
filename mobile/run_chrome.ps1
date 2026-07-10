# Run Flutter on Chrome (requires network for some Google CDN resources).
# Prefer run_windows.ps1 if you see a blank/blue page without text.
Set-Location $PSScriptRoot
flutter pub get

$commonArgs = @(
    "run",
    "-d", "chrome",
    "--wasm",
    "--no-web-resources-cdn",
    "--no-wasm-dry-run"
)

if (Test-Path "maps_secrets.json") {
    $commonArgs += @("--dart-define-from-file=maps_secrets.json")
}

flutter @commonArgs
