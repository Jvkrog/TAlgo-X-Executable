# Downloads the compiled Windows binaries from a GitHub Release into bin\,
# instead of building them locally. Use this on a machine that just needs to
# RUN the binaries, not rebuild them. PowerShell 5.1 compatible (Windows 10
# and 11).
#
# Uses plain HTTPS against GitHub's direct release-asset URLs — these need no
# authentication and no gh CLI, unlike `gh release download`, which calls
# GitHub's GraphQL API under the hood and requires a logged-in gh even for a
# public repo's public releases.
#
# Linux and Windows binaries live in SEPARATE releases (tags ending "-linux"
# and "-win" respectively — see publish-release.sh/.ps1), so this machine
# never downloads the ~120MB Linux binaries alongside its own. Because of
# that split, GitHub's own "latest release" endpoint can't be used directly
# (it tracks one single latest release overall, Linux or Windows, whichever
# was published most recently) — so with no -Tag given, this script instead
# asks the public releases API for the newest "-win"-tagged release.
#
# Usage: .\scripts\fetch-binaries.ps1 [-Tag v1.0.2]   default: latest Windows release
#   -Tag can be given with or without the "-win" suffix, e.g. v1.0.2 or v1.0.2-win

param(
  [string]$Tag = ""
)

$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)
New-Item -ItemType Directory -Force -Path "bin" | Out-Null

$Repo = "Jvkrog/TAlgo-X-Executable"
$Names = @("server.exe", "dualHedgeEngine.exe", "dualBiasHedgeEngine.exe", "gapCaptureEngine.exe", "engine.exe", "scannerService.exe", "talgox.exe", "node.exe")

if ($Tag -ne "") {
  if ($Tag -notlike "*-win") { $Tag = "$Tag-win" }
} else {
  Write-Host "looking up the latest Windows release ..."
  # Public endpoint, no auth needed for a public repo. Releases are returned
  # newest-first, so the first "-win" tag found is the latest one.
  $releases = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases"
  $match = $releases | Where-Object { $_.tag_name -like "*-win" } | Select-Object -First 1
  if (-not $match) {
    Write-Error "couldn't find any Windows release (tag ending -win) at https://github.com/$Repo/releases"
    exit 1
  }
  $Tag = $match.tag_name
  Write-Host "latest Windows release: $Tag"
}

foreach ($name in $Names) {
  $url = "https://github.com/$Repo/releases/download/$Tag/$name"
  Write-Host "downloading $name ..."
  try {
    Invoke-WebRequest -Uri $url -OutFile "bin\$name"
  } catch {
    Write-Error "failed to download $name from $url`ncheck https://github.com/$Repo/releases/tag/$Tag"
    exit 1
  }
}

Write-Host "binaries in bin\ - run scripts\setup.ps1 once to install their npm dependencies."
