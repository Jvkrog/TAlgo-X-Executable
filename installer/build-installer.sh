#!/usr/bin/env bash
# Packages installer/stage/ into a single self-extracting installer,
# installer/Output/TAlgoX-Setup.run — the Linux equivalent of the Windows
# TAlgoX-Setup.exe. No extra tooling needed (no makeself, no Inno Setup
# equivalent) — it's a small bash header script with the tar.gz of
# installer/stage/ appended straight onto the end of the same file.
#
# Run this AFTER installer/prepare-stage.sh.
#
# Usage: ./installer/build-installer.sh
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$HERE"

STAGE="installer/stage"
if [ ! -d "$STAGE" ]; then
  echo "error: installer/stage/ not found — run ./installer/prepare-stage.sh first" >&2
  exit 1
fi

OUT_DIR="installer/Output"
mkdir -p "$OUT_DIR"
OUT="$OUT_DIR/TAlgoX-Setup.run"

HEADER="$(mktemp)"
trap 'rm -f "$HEADER"' EXIT

cat > "$HEADER" <<'HEADER_EOF'
#!/usr/bin/env bash
# TAlgo-X self-extracting installer (Linux) — a normal "download and run"
# installer wrapping the compiled binaries + their npm runtime dependencies,
# so installing needs no git, no npm, no Node knowledge at all.
#
# Everything after the __TALGOX_ARCHIVE_BELOW__ marker line is a tar.gz of
# installer/stage/, appended by installer/build-installer.sh.
set -euo pipefail

SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
MARKER_LINE=$(LC_ALL=C awk '/^__TALGOX_ARCHIVE_BELOW__$/ { print NR + 1; exit }' "$SELF")

echo "TAlgo-X installer"
read -rp "Install directory [$HOME/TAlgo-X]: " DEST
DEST="${DEST:-$HOME/TAlgo-X}"
mkdir -p "$DEST"

echo "extracting to $DEST ..."
tail -n +"$MARKER_LINE" "$SELF" | tar xzf - -C "$DEST"
chmod +x "$DEST"/bin/* 2>/dev/null || true

mkdir -p "$HOME/.local/bin"
ln -sf "$DEST/bin/talgox" "$HOME/.local/bin/talgox"
ln -sf "$DEST/bin/server" "$HOME/.local/bin/webdash"

echo ""
echo "Installed to $DEST"
echo "CLI:      talgox   (or $DEST/bin/talgox)"
echo "WebDash:  webdash  (or $DEST/bin/server, then open http://localhost:4790)"
echo "Credentials are saved to $DEST/.env on first run."
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) echo "Note: $HOME/.local/bin isn't on your PATH yet — add 'export PATH=\"\$HOME/.local/bin:\$PATH\"' to your ~/.bashrc (or ~/.zshrc), or just use the full paths above." ;;
esac
echo ""

read -rp "Launch TAlgo-X CLI now? [Y/n] " LAUNCH
if [[ ! "$LAUNCH" =~ ^[Nn] ]]; then
  exec "$DEST/bin/talgox"
fi
exit 0

__TALGOX_ARCHIVE_BELOW__
HEADER_EOF

cat "$HEADER" > "$OUT"
tar czf - -C "$STAGE" . >> "$OUT"
chmod +x "$OUT"

echo "built $OUT ($(du -h "$OUT" | cut -f1))"
