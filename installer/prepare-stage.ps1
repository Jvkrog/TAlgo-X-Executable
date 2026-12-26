# Assembles installer\stage\ — everything the Inno Setup script packages
# into the offline installer: the 7 compiled binaries, their npm runtime
# dependencies, and the static files webdash needs on disk at runtime.
#
# Run this AFTER scripts\build-binaries.ps1 has produced bin\*.exe (or
# scripts\fetch-binaries.ps1 + scripts\setup.ps1 if you're packaging an
# already-published release instead of a fresh local build).
#
# Usage: .\installer\prepare-stage.ps1

$ErrorActionPreference = "Stop"
$Here = Split-Path -Parent $PSScriptRoot   # repo root (installer\.. )
Set-Location $Here

$Stage = Join-Path $Here "installer\stage"
Remove-Item -Recurse -Force -Path $Stage -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $Stage | Out-Null

$Exes = Get-ChildItem -Path "bin" -Filter "*.exe" -ErrorAction SilentlyContinue
if (-not $Exes -or $Exes.Count -eq 0) {
  Write-Error "no .exe files in bin\ - run scripts\build-binaries.ps1 (or fetch-binaries.ps1 + setup.ps1) first"
  exit 1
}
New-Item -ItemType Directory -Force -Path (Join-Path $Stage "bin") | Out-Null
Copy-Item -Path "bin\*.exe" -Destination (Join-Path $Stage "bin") -Force

# npm runtime dependencies (express, ws, sqlite3, axios, kiteconnect, pm2,
# dotenv) - the binaries' esbuild bundles mark these "external" rather than
# bundling them, so they must exist on disk as real node_modules at runtime.
if (-not (Test-Path "node_modules")) {
  Write-Host "node_modules\ missing - running setup.ps1 (npm install --omit=dev) first ..."
  & .\scripts\setup.ps1
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
Write-Host "copying node_modules\ (this takes a minute - it's a lot of small files) ..."
Copy-Item -Path "node_modules" -Destination $Stage -Recurse -Force

Copy-Item -Path "package.json" -Destination $Stage -Force
Copy-Item -Path "ecosystem.config.js" -Destination $Stage -Force
Copy-Item -Path "logs.js" -Destination $Stage -Force

New-Item -ItemType Directory -Force -Path (Join-Path $Stage "webdash\public") | Out-Null
Copy-Item -Path "webdash\public\*" -Destination (Join-Path $Stage "webdash\public") -Recurse -Force

# indicators/rangeBars.js - the one file webdash/server.js reads fresh off
# disk and sends straight to the browser (range-bar charting runs client-
# side), rather than require()'ing it - so it needs to exist as a loose
# file here too, unlike the rest of indicators/ (compiled into bin/server).
New-Item -ItemType Directory -Force -Path (Join-Path $Stage "indicators") | Out-Null
Copy-Item -Path "indicators\rangeBars.js" -Destination (Join-Path $Stage "indicators") -Force

Write-Host "staged in installer\stage\ - now compile installer\TAlgoX-Setup.iss with Inno Setup (iscc.exe)."
