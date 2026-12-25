#!/usr/bin/env bash
# Downloads the compiled Linux binaries from a GitHub Release into bin/,
# instead of building them locally. Use this on a machine that just needs to
# RUN the binaries (e.g. after a fresh clone), not rebuild them.
#
# Uses plain HTTPS against GitHub's direct release-asset URLs — these need no
# authentication and no gh CLI, unlike `gh release download`, which calls
# GitHub's GraphQL API under the hood and requires a logged-in gh even for a
# public repo's public releases (a real gotcha, not specific to one machine).
#
# Linux and Windows binaries live in SEPARATE releases (tags ending "-linux"
# and "-win" respectively — see publish-release.sh/.ps1), so a Linux machine
# never downloads the ~85MB Windows .exe files alongside its own. Because of
# that split, GitHub's own "latest release" endpoint can't be used directly
# (it tracks one single latest release overall, Linux or Windows, whichever
# was published most recently) — so with no tag given, this script instead
# asks the public releases API for the newest "-linux"-tagged release.
#
# Usage: bash scripts/fetch-binaries.sh [tag]   default: latest Linux release
#   tag can be given with or without the "-linux" suffix, e.g. v1.0.2 or v1.0.2-linux
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HERE"
TAG="${1:-}"
REPO="Jvkrog/TAlgo-X-Executable"
NAMES=(server dualHedgeEngine dualBiasHedgeEngine gapCaptureEngine engine scannerService talgox node)
mkdir -p bin

if [ -n "$TAG" ]; then
  [[ "$TAG" == *-linux ]] || TAG="$TAG-linux"
else
  echo "looking up the latest Linux release ..."
  # Public endpoint, no auth needed for a public repo. Releases are returned
  # newest-first, so the first "-linux" tag found is the latest one.
  TAG="$(curl -fsSL "https://api.github.com/repos/$REPO/releases" \
    | grep -o '"tag_name": *"[^"]*-linux"' \
    | head -n1 \
    | sed -E 's/.*"([^"]+)"$/\1/')"
  [ -n "$TAG" ] || { echo "couldn't find any Linux release (tag ending -linux) at https://github.com/$REPO/releases"; exit 1; }
  echo "latest Linux release: $TAG"
fi

for name in "${NAMES[@]}"; do
  URL="https://github.com/$REPO/releases/download/$TAG/$name"
  echo "downloading $name ..."
  curl -fL --retry 3 -o "bin/$name" "$URL" || {
    echo "failed to download $name from $URL"
    echo "check https://github.com/$REPO/releases/tag/$TAG"
    exit 1
  }
done

chmod +x bin/*
echo "binaries in bin/ — run scripts/setup.sh once to install their npm dependencies."
