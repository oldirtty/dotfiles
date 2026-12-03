#!/usr/bin/env bash
# scripts/install-fonts.sh
set -euo pipefail

FONT_DIR="$HOME/.local/share/fonts"
SF_PRO_URL="https://github.com/sahibjotsaggu/San-Francisco-Pro-Fonts/archive/HEAD.tar.gz"
EDLO_URL="https://raw.githubusercontent.com/ehamiter/Edlo/master"
TAMZEN_URL="https://raw.githubusercontent.com/sunaku/tamzen-font/master/otb"

mkdir -p "$FONT_DIR"

# install_archive <name> <url>
install_archive() {
  local name="$1" url="$2"
  local dest="$FONT_DIR/$name" tmp_extract tmp_dest
  [ -d "$dest" ] && return

  echo "Installing font: $name"
  tmp_extract=$(mktemp -d)
  tmp_dest=$(mktemp -d)

  curl -fsSL "$url" | tar -xz -C "$tmp_extract"
  find "$tmp_extract" -type f \( -iname '*.ttf' -o -iname '*.otf' \) -exec cp {} "$tmp_dest"/ \;
  rm -rf "$tmp_extract"

  if [ -z "$(ls -A "$tmp_dest")" ]; then
    rm -rf "$tmp_dest"
    echo "Error: no font files found for $name" >&2
    return 1
  fi

  chmod 755 "$tmp_dest"
  mv "$tmp_dest" "$dest"
}

# install_raw_files <name> <base_url> <file1> [file2...]
install_raw_files() {
  local name="$1" base_url="$2"; shift 2
  local dest="$FONT_DIR/$name" tmp_dest
  [ -d "$dest" ] && return

  echo "Installing font: $name"
  tmp_dest=$(mktemp -d)

  for file in "$@"; do
    curl -fsSL "$base_url/$file" -o "$tmp_dest/$file"
  done

  chmod 755 "$tmp_dest"
  mv "$tmp_dest" "$dest"
}

install_archive SanFranciscoPro "$SF_PRO_URL"
install_raw_files EdloNF "$EDLO_URL" edlo-nerd-font.ttf
install_raw_files Tamzen "$TAMZEN_URL" Tamzen10x20b.otb Tamzen10x20r.otb

fc-cache -f
