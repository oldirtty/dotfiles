#!/usr/bin/env bash
# scripts/install-icons.sh
set -euo pipefail

ICON_DIR="$HOME/.local/share/icons"
REPO_DIR="$ICON_DIR/gruvbox-plus-icon-pack"
REPO_URL="https://github.com/SylEleuth/gruvbox-plus-icon-pack.git"
THEME_NAME="Gruvbox-Plus-Dark"
SRC_DIR="$REPO_DIR/$THEME_NAME"
DEST_DIR="$ICON_DIR/$THEME_NAME"

mkdir -p "$ICON_DIR"

if [ ! -d "$REPO_DIR/.git" ]; then
  echo "Cloning gruvbox-plus-icon-pack into $REPO_DIR..."
  git clone --depth 1 "$REPO_URL" "$REPO_DIR"
fi

if [ ! -d "$SRC_DIR" ]; then
  echo "Missing theme directory: $SRC_DIR" >&2
  exit 1
fi

echo "Installing $THEME_NAME to $DEST_DIR..."
rm -rf "$DEST_DIR"
cp -a "$SRC_DIR" "$DEST_DIR"

# App links: aliases live alongside targets in apps/scalable/
applink() {
  local apps_dir="$DEST_DIR/apps/scalable"
  [ -e "$apps_dir/$2.svg" ] || { echo "Missing target: $apps_dir/$2.svg" >&2; exit 1; }
  ln -sfnv "$2.svg" "$apps_dir/$1.svg"
}

applink rocks.spotifast.Spotifast spotify-client
applink spotifast spotify-client

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$DEST_DIR"
fi

echo "Done: $DEST_DIR"
