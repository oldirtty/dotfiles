#!/usr/bin/env bash
# scripts/install-macos-cursor.sh
set -euo pipefail

ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
CURSOR_THEME="macOS-White"
THEME_PATH="$ICON_DIR/$CURSOR_THEME"

mkdir -p "$ICON_DIR"

if [ ! -d "$THEME_PATH" ]; then
  echo "Installing cursor theme: $CURSOR_THEME"

  tmp=$(mktemp)
  tmp_extract=$(mktemp -d)

  curl -fsSL "https://github.com/ful1e5/apple_cursor/releases/download/v2.0.1/macOS-White.tar.xz" -o "$tmp"
  tar -xf "$tmp" -C "$tmp_extract"
  mv "$tmp_extract/$CURSOR_THEME" "$ICON_DIR/"

  rm -rf "$tmp" "$tmp_extract"
  echo "Cursor theme installed successfully at: $THEME_PATH"
else
  echo "Cursor theme $CURSOR_THEME already installed. Skipping."
fi

if command -v gsettings &>/dev/null; then
  gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_THEME"
  echo "Cursor theme set as default via gsettings"
fi
