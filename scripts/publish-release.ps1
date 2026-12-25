# Publishes the compiled Windows binaries in bin\ as assets on a GitHub
# Release. Mirrors scripts/publish-release.sh. Needs the gh CLI, logged in
# (gh auth login, once). PowerShell 5.1 compatible (Windows 10 and 11).
#
# Linux and Windows binaries are published as SEPARATE releases (a "-win"
# tag suffix is appended automatically), so this release never carries the
# ~120MB Linux binaries too. fetch-binaries.ps1 only ever fetches "-win" tags.
#
# Usage: .\scripts\publish-release.ps1 -Tag v1.0.2   (accepts "v1.0.2" or "v1.0.2-win" either way)
#   -> actually publishes as tag v1.0.2-win

param(
  [Parameter(Mandatory = $true)][string]$Tag
)

$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)

if ($Tag -notlike "*-win") { $Tag = "$Tag-win" }

# Safety net: only .exe files ever get uploaded here, even if bin\ somehow
# still has Linux leftovers in it (build-binaries.ps1 wipes bin\ first now,
# but this guards older checkouts/habits too).
$Assets = Get-ChildItem -Path "bin" -Filter "*.exe" -ErrorAction SilentlyContinue
if (-not $Assets -or $Assets.Count -eq 0) {
  Write-Error "no .exe files found in bin\ - run build-binaries.ps1 first"
  exit 1
}
$AssetPaths = @((Join-Path "bin" "*.exe"))

# Also publish the GUI installer, if one's been built (installer\prepare-
# stage.ps1 + Inno Setup - see installer\TAlgoX-Setup.iss). Optional: most
# machines publishing a release won't have Inno Setup installed, and that's
# fine, the raw binaries still work without it.
$InstallerExe = "installer\Output\TAlgoX-Setup.exe"
if (Test-Path $InstallerExe) {
  $AssetPaths += $InstallerExe
  Write-Host "including $InstallerExe"
}

# Windows PowerShell 5.1 quirk: with $ErrorActionPreference = "Stop", ANY
# stderr output from a native command (even redirected with 2>$null) is
# promoted to a terminating error - so "gh release view" printing its
# expected "release not found" to stderr (when $Tag doesn't exist yet) would
# otherwise abort this script. Temporarily relax EAP around just this call.
$prevEAP = $ErrorActionPreference
$ErrorActionPreference = "Continue"
$existing = & gh release view $Tag 2>$null
$viewExitCode = $LASTEXITCODE
$ErrorActionPreference = $prevEAP

if ($viewExitCode -eq 0) {
  & gh release upload $Tag @AssetPaths --clobber
} else {
  & gh release create $Tag @AssetPaths `
    --title $Tag `
    --notes "Windows binaries: webdash/server, dualHedgeEngine, dualBiasHedgeEngine, gapCaptureEngine, engine, scannerService, talgox, plus a plain node.exe runtime (needed by PM2's own daemon - see MANIFEST-BIN.md), built $(Get-Date -Format o) on $env:PROCESSOR_ARCHITECTURE Windows. TAlgoX-Setup.exe (when present) is the GUI installer - everything else is the raw binaries for a manual install."
}
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "published $Tag. Fetch on any Windows machine with: bash scripts/fetch-binaries.sh $Tag  (or: gh release download $Tag -D bin --clobber)"
