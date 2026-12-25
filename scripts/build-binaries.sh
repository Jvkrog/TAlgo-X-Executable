#!/usr/bin/env bash
# Builds compiled, standalone binaries (Node SEA: Single Executable Applications)
# for the listed entrypoints. Each binary embeds the Node runtime + your bundled
# code (minified, no local .js left to read). npm-installed dependencies
# (express, ws, sqlite3, axios, kiteconnect, pm2, dotenv) are NOT embedded —
# they stay external and must be present in node_modules/ next to the binary
# (run `npm install --omit=dev` once on the target machine; see scripts/setup.sh).
#
# IMPORTANT: a binary built here only runs on a matching OS + CPU architecture
# (it embeds a literal copy of this machine's Node binary). Build ON the
# target machine, or on a machine with the same OS/arch, not cross-platform.
#
# The .js source for these entrypoints is NOT in this repo (that's the point —
# see MANIFEST-BIN.md). This script bundles them straight from your other,
# unmasked TAlgo-X checkout instead, the same way scripts/sync-core.sh pulls
# from ../TAlgo-X-core.
#
# NODE_BIN: the Node binary to embed in each executable ("the donor"). Must
# be an official nodejs.org build — a distro/apt-packaged Node (e.g. Ubuntu's
# own) is commonly stripped of the section headers postject needs to patch
# in the SEA blob, and injection fails with "Could not find the sentinel".
# Download the official build once and point NODE_BIN at it, e.g.:
#   curl -LO https://nodejs.org/dist/v22.22.1/node-v22.22.1-linux-x64.tar.xz
#   tar xf node-v22.22.1-linux-x64.tar.xz
#   export NODE_BIN=$PWD/node-v22.22.1-linux-x64/bin/node
# This does NOT change which Node runs your engines day to day — it is only
# the copy embedded inside the compiled bin/* files.
#
# Usage: bash scripts/build-binaries.sh [path-to-TAlgo-X checkout]   default: ../TAlgo-X
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
SRC_REPO="${1:-$HERE/../TAlgo-X}"
NODE_BIN="${NODE_BIN:-$(command -v node)}"
[ -d "$SRC_REPO" ] || { echo "TAlgo-X checkout not found at $SRC_REPO (pass its path as an argument, or clone it there)"; exit 1; }
cd "$HERE"
rm -rf bin && mkdir -p bin   # bin/ is build output only — wipe it first so a
                             # leftover Windows .exe from an earlier build in
                             # this same checkout never rides along into a
                             # Linux publish.
# "src:name" — name defaults to the basename when omitted. toolbox.js is
# compiled to "talgox" (not "toolbox") to match package.json's bin entry and
# the README's documented command name. engine.js and scannerService.js are
# now compiled too, alongside the three hedge-variant engines and webdash —
# so PM2 can run every process this platform offers from a bin/<name>
# binary (see utils/pm2Target.js and ecosystem.config.js in the private
# TAlgo-X repo), with none of the shared strategy/hedge/core/gates/scanner/
# riskObserver/ai source left as loose, readable .js in this (public) repo.
# Compiling the CLI itself matters just as much as the engines: toolbox.js
# directly requires that same shared library, so it's the last thing that
# would otherwise force all of it to stay on disk as plain source — see
# MANIFEST-BIN.md's "What this does and doesn't hide" section.
ENTRYPOINTS=(webdash/server.js dualHedgeEngine.js dualBiasHedgeEngine.js gapCaptureEngine.js engine.js scannerService.js toolbox.js:talgox)

for entry in "${ENTRYPOINTS[@]}"; do
  src="${entry%%:*}"
  name="${entry#*:}"
  [ "$name" = "$entry" ] && name="$(basename "$src" .js)"   # no ":name" given
  [ -f "$SRC_REPO/$src" ] || { echo "missing in $SRC_REPO: $src"; exit 1; }
  echo "=== building $SRC_REPO/$src -> bin/$name ==="
  npx esbuild "$SRC_REPO/$src" --bundle --platform=node --target=node22 --minify --legal-comments=none \
    --banner:js='const{createRequire}=require("node:module");require=createRequire(__filename);' \
    --external:express --external:ws --external:sqlite3 --external:axios --external:kiteconnect \
    --external:pm2 --external:dotenv \
    --outfile="/tmp/${name}.bundle.js"
  echo "{\"main\":\"/tmp/${name}.bundle.js\",\"output\":\"/tmp/${name}.blob\",\"disableExperimentalSEAWarning\":true}" > "/tmp/${name}.sea-config.json"
  # Must use the SAME Node binary as the donor ($NODE_BIN) to generate the SEA
  # blob, not whatever "node" happens to be on PATH. A blob built by one Node
  # version injected into a different version's donor binary crashes instantly
  # (segfault, no output) because the blob format isn't guaranteed compatible
  # across versions.
  "$NODE_BIN" --experimental-sea-config "/tmp/${name}.sea-config.json"
  cp "$NODE_BIN" "bin/$name"
  npx postject "bin/$name" NODE_SEA_BLOB "/tmp/${name}.blob" \
    --sentinel-fuse NODE_SEA_FUSE_fce680ab2cc467b6e072b8b5df1996b2
  chmod +x "bin/$name"
  rm -f "/tmp/${name}.bundle.js" "/tmp/${name}.blob" "/tmp/${name}.sea-config.json"
done

# Also ship a plain, unmodified copy of the donor Node binary itself as
# bin/node (NOT SEA-injected — just the real node runtime). PM2's own daemon
# (lib/Client.js: launchDaemon) spawns itself with `which('node') ||
# process.execPath`; inside a compiled SEA binary, process.execPath is the
# compiled app itself, not a general-purpose node, so without a real `node`
# resolvable on PATH, PM2 can never launch its background daemon and
# pm2.connect() hangs forever ("Connecting to PM2..." never resolves).
# utils/pm2Target.js (in the private TAlgo-X repo) prepends this file's
# folder to PATH at startup so PM2's own `which('node')` check finds it.
cp "$NODE_BIN" bin/node
chmod +x bin/node

echo "done — binaries in bin/"
