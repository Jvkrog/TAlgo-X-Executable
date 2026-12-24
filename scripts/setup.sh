#!/usr/bin/env bash
# One-time setup for the compiled distribution. Installs the npm dependencies
# the compiled binaries in bin/ load at runtime (they are NOT embedded in the
# binary — see MANIFEST-BIN.md). Run this once per machine, from the repo root.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HERE"
npm install --omit=dev
# sqlite3 ships a native addon; npm compiles/fetches it for this machine's
# Node/OS/arch automatically as part of the install above.
echo "setup complete. The compiled binaries in bin/ can now run from the repo root."
