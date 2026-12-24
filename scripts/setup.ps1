# One-time setup for the compiled Windows distribution. Installs the npm
# dependencies the compiled .exe binaries in bin\ load at runtime (they are
# NOT embedded in the binary — see MANIFEST-BIN.md). Run once per machine,
# from the repo root. PowerShell 5.1 compatible (Windows 10 and 11).
$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)
npm install --omit=dev
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
# sqlite3 ships prebuilt binaries for common platforms (incl. win32-x64) via
# prebuild-install, so this normally does NOT need Visual Studio Build Tools.
# If it falls back to compiling from source, install "Desktop development
# with C++" from the Visual Studio Build Tools installer and retry.
Write-Host "setup complete. The compiled binaries in bin\ can now run from the repo root."
