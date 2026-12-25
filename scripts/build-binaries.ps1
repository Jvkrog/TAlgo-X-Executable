# Builds compiled, standalone Windows binaries (Node SEA: Single Executable
# Applications) for the listed entrypoints. Windows PowerShell 5.1 compatible
# (works on Windows 10 as well as 11) — avoids PS7-only syntax like && / ??.
#
# Mirrors scripts/build-binaries.sh (the Linux version). SEA binaries are not
# cross-compilable: this must be run ON Windows to produce a working .exe,
# the same way build-binaries.sh must run on Linux to produce an ELF binary.
#
# NodeBin: path to node.exe to embed in each executable (the "donor"). Use an
# official nodejs.org Windows build (node-vX.Y.Z-win-x64.zip), NOT a version
# installed via winget/choco/nvm-windows if you're not sure of its provenance
# — must be the exact same node.exe used to generate the SEA blob below, or
# the binary crashes instantly (see the Linux script's notes on this).
#
# Usage (PowerShell):
#   $env:NODE_BIN = "C:\path\to\node-v22.22.1-win-x64\node.exe"
#   .\scripts\build-binaries.ps1 [-SrcRepo "C:\path\to\TAlgo-X"]

param(
  [string]$SrcRepo = (Join-Path (Split-Path -Parent $PSScriptRoot) "..\TAlgo-X")
)

$ErrorActionPreference = "Stop"

$Here = Split-Path -Parent $PSScriptRoot
$SrcRepo = (Resolve-Path -LiteralPath $SrcRepo -ErrorAction SilentlyContinue)
if (-not $SrcRepo) {
  Write-Error "TAlgo-X checkout not found (pass -SrcRepo, or clone it as a sibling of this repo)"
  exit 1
}

$NodeBin = $env:NODE_BIN
if (-not $NodeBin) {
  Write-Error "Set `$env:NODE_BIN to the official nodejs.org node.exe to use as the donor (see this script's header comment)."
  exit 1
}
if (-not (Test-Path -LiteralPath $NodeBin)) {
  Write-Error "NODE_BIN not found at: $NodeBin"
  exit 1
}

Set-Location $Here
# bin\ is build output only — wipe it first so a leftover Linux binary from an
# earlier build in this same checkout never rides along into a Windows publish.
Remove-Item -Recurse -Force -Path "bin" -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path "bin" | Out-Null

# Each entry is "src.js" (output name = basename) or "src.js:outname" when
# they differ. toolbox.js is compiled to "talgox" (not "toolbox") to match
# package.json's bin entry and the README's documented command name.
# engine.js and scannerService.js are compiled too, alongside the three
# hedge-variant engines and webdash — so PM2 can run every process this
# platform offers from a bin\<name>.exe binary (see utils\pm2Target.js and
# ecosystem.config.js in the private TAlgo-X repo), with none of the shared
# strategy/hedge/core/gates/scanner/riskObserver/ai source left as loose,
# readable .js in this (public) repo. Compiling the CLI itself matters just
# as much as the engines: toolbox.js directly requires that same shared
# library, so it's the last thing that would otherwise force all of it to
# stay on disk as plain source — see MANIFEST-BIN.md's "What this does and
# doesn't hide" section.
$Entrypoints = @("webdash\server.js", "dualHedgeEngine.js", "dualBiasHedgeEngine.js", "gapCaptureEngine.js", "engine.js", "scannerService.js", "toolbox.js:talgox")
$Temp = $env:TEMP

$HaveSigntool = $null -ne (Get-Command signtool.exe -ErrorAction SilentlyContinue)
if (-not $HaveSigntool) {
  Write-Warning "signtool.exe not found (ships with the Windows SDK). If NODE_BIN's node.exe is code-signed (official nodejs.org builds are), injection can fail or produce a broken binary unless its signature is stripped first. Install the Windows SDK (or just the 'Windows SDK Signing Tools for Desktop Apps' component) if the build below fails."
}

foreach ($entry in $Entrypoints) {
  $parts = $entry -split ":", 2
  $src = $parts[0]
  if ($parts.Length -gt 1) { $name = $parts[1] } else { $name = [System.IO.Path]::GetFileNameWithoutExtension($src) }
  $srcPath = Join-Path $SrcRepo $src
  if (-not (Test-Path -LiteralPath $srcPath)) {
    Write-Error "missing in $SrcRepo : $src"
    exit 1
  }
  Write-Host "=== building $srcPath -> bin\$name.exe ==="

  $bundleJs = Join-Path $Temp "$name.bundle.js"
  $blobFile = Join-Path $Temp "$name.blob"
  $configFile = Join-Path $Temp "$name.sea-config.json"
  $outExe = "bin\$name.exe"

  # Single quotes inside the banner, not double: PowerShell's nested-quote
  # escaping (`") does not survive being re-parsed by npx.cmd (a batch-file
  # wrapper around node), and silently drops the inner quotes, producing
  # invalid JS ("require(node:module)" with no quotes at all). Single and
  # double quotes are equivalent in JS, so this sidesteps the problem.
  & npx esbuild $srcPath --bundle --platform=node --target=node22 --minify --legal-comments=none `
    --banner:js="const{createRequire}=require('node:module');require=createRequire(__filename);" `
    --external:express --external:ws --external:sqlite3 --external:axios --external:kiteconnect `
    --external:pm2 --external:dotenv `
    --outfile="$bundleJs"
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

  $config = @{
    main = $bundleJs
    output = $blobFile
    disableExperimentalSEAWarning = $true
  } | ConvertTo-Json
  Set-Content -Path $configFile -Value $config -Encoding utf8

  # Must use the SAME node.exe as the donor to generate the blob, not whatever
  # "node" happens to be on PATH — see the .sh script's comment on this bug.
  & "$NodeBin" --experimental-sea-config "$configFile"
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

  Copy-Item -Path "$NodeBin" -Destination $outExe -Force

  if ($HaveSigntool) {
    # Remove the donor's code signature before injection — Node's own docs
    # say this is required on Windows or the injected binary can fail/corrupt.
    # Relax EAP around this one call: in Windows PowerShell 5.1, any stderr
    # output from a native command is promoted to a terminating error under
    # $ErrorActionPreference = "Stop", even when redirected with 2>$null —
    # and signtool can print a warning here without that being fatal.
    $prevEAP = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & signtool.exe remove /s $outExe 2>$null
    $ErrorActionPreference = $prevEAP
  }

  & npx postject $outExe NODE_SEA_BLOB "$blobFile" `
    --sentinel-fuse NODE_SEA_FUSE_fce680ab2cc467b6e072b8b5df1996b2
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

  Remove-Item -Force $bundleJs, $blobFile, $configFile -ErrorAction SilentlyContinue
}


# Also ship a plain, unmodified copy of the donor node.exe itself as
# bin\node.exe (NOT SEA-injected — just the real node runtime, unsigned-
# signature-stripping doesn't apply here either). PM2's own daemon
# (lib/Client.js: launchDaemon) spawns itself with `which('node') ||
# process.execPath`; inside a compiled SEA binary, process.execPath is the
# compiled app itself, not a general-purpose node, so without a real
# node.exe resolvable on PATH, PM2 can never launch its background daemon
# and pm2.connect() hangs forever ("Connecting to PM2..." never resolves).
# utils\pm2Target.js (in the private TAlgo-X repo) prepends this file's
# folder to PATH at startup so PM2's own `which('node')` check finds it.
Copy-Item -Path "$NodeBin" -Destination "bin\node.exe" -Force

Write-Host "done - binaries in bin\"
Write-Host "Note: these .exe files are unsigned. Windows SmartScreen will warn on first run (More info -> Run anyway). Code-sign them separately if you want to avoid that."
