#!/usr/bin/env bash
# scripts/install-dotter.sh
set -euo pipefail

DEST="$HOME/.local/bin/dotter"
[ -x "$DEST" ] && { echo "dotter is already installed"; exit 0; }

case "$(uname -m)" in
  x86_64)  asset=dotter-linux-x64-musl ;;
  aarch64) asset=dotter-linux-arm64-musl ;;
  *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

mkdir -p "$(dirname "$DEST")"
curl -fsSL "https://github.com/SuperCuber/dotter/releases/latest/download/$asset" -o "$DEST"
chmod +x "$DEST"
echo "dotter installed successfully."
