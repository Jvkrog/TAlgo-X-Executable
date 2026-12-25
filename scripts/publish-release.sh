#!/usr/bin/env bash
# Publishes bin/* (built by scripts/build-binaries.sh) as assets on a tagged
# GitHub Release, instead of committing them to the git tree. Avoids Git LFS
# entirely (no S3 upload step, no 100MB file-size limit to work around).
#
# Linux and Windows binaries are published as SEPARATE releases (a "-linux"
# tag suffix is appended automatically), so neither release carries the
# other platform's ~85-125MB files. scripts/fetch-binaries.sh only ever
# fetches from "-linux" tags; fetch-binaries.ps1 only from "-win" ones.
#
# Usage: bash scripts/publish-release.sh v1.0.0   (pick any new version; bump it each time you rebuild)
#        -> actually publishes as tag v1.0.0-linux
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HERE"
BASE_TAG="${1:?usage: bash scripts/publish-release.sh <tag, e.g. v1.0.1>}"
TAG="${BASE_TAG%-linux}-linux"   # normalize: accept "v1.0.1" or "v1.0.1-linux" either way
[ -d bin ] && ls bin/* >/dev/null 2>&1 || { echo "bin/ is empty — run scripts/build-binaries.sh first"; exit 1; }
command -v gh >/dev/null || { echo "gh (GitHub CLI) not found — install it (https://cli.github.com) and run 'gh auth login' once"; exit 1; }

# Safety net: only ever upload the non-.exe binaries, even if bin/ somehow
# still has Windows leftovers in it (build-binaries.sh wipes bin/ first now,
# but this guards older checkouts/habits too).
shopt -s nullglob
ASSETS=()
for f in bin/*; do
  [[ "$f" == *.exe ]] && continue
  ASSETS+=("$f")
done
[ "${#ASSETS[@]}" -gt 0 ] || { echo "no Linux binaries found in bin/ (only .exe files?) — run scripts/build-binaries.sh first"; exit 1; }

# Also publish the self-extracting installer, if one's been built
# (installer/prepare-stage.sh + installer/build-installer.sh). Optional:
# the raw binaries still work fine without it.
INSTALLER="installer/Output/TAlgoX-Setup.run"
if [ -f "$INSTALLER" ]; then
  ASSETS+=("$INSTALLER")
  echo "including $INSTALLER"
fi

NOTES="Linux binaries: webdash/server, dualHedgeEngine, dualBiasHedgeEngine, gapCaptureEngine, engine, scannerService, talgox, plus a plain node runtime (needed by PM2's own daemon — see MANIFEST-BIN.md), built $(date -u +%Y-%m-%dT%H:%M:%SZ) on $(uname -m) $(. /etc/os-release 2>/dev/null; echo "$PRETTY_NAME"). TAlgoX-Setup.run (when present) is the self-extracting installer — everything else is the raw binaries for a manual install."

if gh release view "$TAG" >/dev/null 2>&1; then
  gh release upload "$TAG" "${ASSETS[@]}" --clobber
else
  gh release create "$TAG" "${ASSETS[@]}" \
    --title "$TAG — compiled Linux binaries" \
    --notes "$NOTES"
fi

echo "published $TAG. Fetch on any machine with: bash scripts/fetch-binaries.sh $TAG"
