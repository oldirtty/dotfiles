#!/usr/bin/env bash
# scripts/install-keyd.sh
set -euo pipefail

command -v keyd >/dev/null 2>&1 || exit 0

SRC="$HOME/.dotfiles/system/keyd/default.conf"
DEST="/etc/keyd/default.conf"

if [[ -f "$DEST" ]] && cmp -s "$SRC" "$DEST" && systemctl is-active --quiet keyd; then
  exit 0
fi

echo "Configuring keyd..."
sudo install -Dm644 -o root -g root "$SRC" "$DEST"

if systemctl is-active --quiet keyd; then
  sudo systemctl enable keyd
  sudo keyd reload
else
  sudo systemctl enable --now keyd
fi
