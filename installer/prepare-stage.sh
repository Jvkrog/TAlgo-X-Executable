#!/usr/bin/env bash
# Assembles installer/stage/ — everything the Linux self-extracting
# installer packages: the 7 compiled binaries, their npm runtime
# dependencies, and the static files webdash needs on disk at runtime.
#
# Run this AFTER scripts/build-binaries.sh has produced bin/* (or
# scripts/fetch-binaries.sh + scripts/setup.sh if you're packaging an
# already-published release instead of a fresh local build).
#
# Usage: ./installer/prepare-stage.sh
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$HERE"

STAGE="installer/stage"
rm -rf "$STAGE"
mkdir -p "$STAGE/bin"

shopt -s nullglob
EXES=(bin/*)
if [ ${#EXES[@]} -eq 0 ]; then
  echo "error: no files in bin/ — run scripts/build-binaries.sh (or fetch-binaries.sh + setup.sh) first" >&2
  exit 1
fi
cp bin/* "$STAGE/bin/"
chmod +x "$STAGE"/bin/*

# npm runtime dependencies (express, ws, sqlite3, axios, kiteconnect, pm2,
# dotenv) - the binaries' esbuild bundles mark these "external" rather than
# bundling them, so they must exist on disk as real node_modules at runtime.
if [ ! -d node_modules ]; then
  echo "node_modules/ missing — running setup.sh (npm install --omit=dev) first ..."
  ./scripts/setup.sh
fi
echo "copying node_modules/ (this takes a minute — it's a lot of small files) ..."
cp -r node_modules "$STAGE/"

cp package.json "$STAGE/"
cp ecosystem.config.js "$STAGE/"
cp logs.js "$STAGE/"

mkdir -p "$STAGE/webdash/public"
cp -r webdash/public/* "$STAGE/webdash/public/"

# indicators/rangeBars.js - the one file webdash/server.js reads fresh off
# disk and sends straight to the browser (range-bar charting runs client-
# side), rather than require()'ing it - so it needs to exist as a loose
# file here too, unlike the rest of indicators/ (compiled into bin/server).
mkdir -p "$STAGE/indicators"
cp indicators/rangeBars.js "$STAGE/indicators/"

echo "staged in installer/stage/ — now run ./installer/build-installer.sh"
