#!/usr/bin/env bash
# scripts/install-fonts.sh
set -euo pipefail

FONT_DIR="$HOME/.local/share/fonts"
EDLO_URL="https://github.com/ehamiter/Edlo/archive/HEAD.tar.gz"
SF_PRO_URL="https://github.com/sahibjotsaggu/San-Francisco-Pro-Fonts/archive/HEAD.tar.gz"

mkdir -p "$FONT_DIR"

# install_font <name> <url> [find filter args...]
install_font() {
  local name="$1" url="$2"; shift 2
  local dest="$FONT_DIR/$name" tmp_extract tmp_dest
  [ -d "$dest" ] && return

  echo "Installing font: $name"
  tmp_extract=$(mktemp -d)
  tmp_dest=$(mktemp -d)

  curl -fsSL "$url" | tar -xz -C "$tmp_extract"
  find "$tmp_extract" -type f "$@" \( -iname '*.ttf' -o -iname '*.otf' \) -exec cp {} "$tmp_dest"/ \;
  rm -rf "$tmp_extract"

  if [ -z "$(ls -A "$tmp_dest")" ]; then
    rm -rf "$tmp_dest"
    echo "Error: no font files found for $name" >&2
    return 1
  fi

  chmod 755 "$tmp_dest"
  mv "$tmp_dest" "$dest"
}

install_font EdloNF "$EDLO_URL" -ipath '*nerd*'
install_font SanFranciscoPro "$SF_PRO_URL"

fc-cache -f
