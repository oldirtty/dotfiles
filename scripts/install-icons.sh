#!/usr/bin/env bash
# scripts/install-icons.sh
set -euo pipefail

ICON_DIR="$HOME/.local/share/icons"
REPO_DIR="$ICON_DIR/Colloid-icon-theme"
REPO_URL="https://github.com/vinceliuice/Colloid-icon-theme.git"

mkdir -p "$ICON_DIR"

if [ ! -d "$REPO_DIR/.git" ]; then
  echo "Cloning Colloid-icon-theme into $REPO_DIR..."
  git clone --depth 1 "$REPO_URL" "$REPO_DIR"
else
  echo "Updating existing Colloid-icon-theme repository..."
  git -C "$REPO_DIR" pull --ff-only
fi

cd "$REPO_DIR"
mkdir -p links/apps/scalable

# App links: aliases live in links/apps/scalable/ and resolve to targets in src/apps/scalable/
applink() {
  [ -e "src/apps/scalable/$2.svg" ] || { echo "missing target: src/apps/scalable/$2.svg" >&2; exit 1; }
  ln -sfnv "$2.svg" "links/apps/scalable/$1.svg"
}

applink rocks.spotifast.Spotifast spotify-client
applink spotifast spotify-client
applink Vesktop vesktop
applink dev.rockorager.monstar terminal
applink monstar terminal
applink pcmanfm-qt file-manager
applink luciole file-manager
applink dev.noctalia.luciole file-manager

echo "Installing Colloid icon theme to $ICON_DIR..."
./install.sh -d "$ICON_DIR" "$@"
