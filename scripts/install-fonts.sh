#!/usr/bin/env bash
# scripts/install-fonts.sh
set -euo pipefail

FONT_DIR="$HOME/.local/share/fonts"
ADWAITA_VERSION="51.0"
NERD_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download"
ADWAITA_URL="https://download.gnome.org/sources/adwaita-fonts/${ADWAITA_VERSION%%.*}/adwaita-fonts-$ADWAITA_VERSION.tar.xz"

mkdir -p "$FONT_DIR"

# install_font <name> <url> [tar args]
install_font() {
  local name="$1" url="$2"; shift 2
  local dest="$FONT_DIR/$name" tmp
  [ -d "$dest" ] && return
  echo "Installing font: $name"
  tmp=$(mktemp -d)
  curl -fsSL "$url" | tar -xJ -C "$tmp" "$@"
  chmod 755 "$tmp"
  mv "$tmp" "$dest"
}

install_font JetBrainsMonoNF "$NERD_URL/JetBrainsMono.tar.xz"
install_font TerminessNF "$NERD_URL/Terminus.tar.xz"
install_font AdwaitaSans "$ADWAITA_URL" --strip-components=2 --wildcards '*/sans/*.ttf'

fc-cache -f
