#!/usr/bin/env bash
# scripts/install-fonts.sh
set -euo pipefail

FONT_DIR="$HOME/.local/share/fonts"
SF_PRO_URL="https://github.com/sahibjotsaggu/San-Francisco-Pro-Fonts/archive/HEAD.tar.gz"
NERD_SYMBOLS_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz"
IOSKELEY_URL="https://github.com/ahatem/IoskeleyMono/releases/download/v2.2.0/IoskeleyMono.zip"
IOSKELEY_NL_URL="https://github.com/ahatem/IoskeleyMono/releases/download/v2.2.0/IoskeleyMono-NL.zip"

mkdir -p "$FONT_DIR"

# install_archive <name> <url> [format: z|J|zip]
install_archive() {
  local name="$1" url="$2" comp="${3:-z}"
  local dest="$FONT_DIR/$name" tmp_extract tmp_dest
  [ -d "$dest" ] && return

  echo "Installing font: $name"
  tmp_extract=$(mktemp -d)
  tmp_dest=$(mktemp -d)

  if [ "$comp" = zip ]; then
    curl -fsSL "$url" -o "$tmp_extract/archive.zip"
    unzip -q "$tmp_extract/archive.zip" -d "$tmp_extract"
  else
    curl -fsSL "$url" | tar -x"$comp" -C "$tmp_extract"
  fi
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

install_archive SanFranciscoPro "$SF_PRO_URL"
install_archive NerdFontsSymbolsOnly "$NERD_SYMBOLS_URL" J
install_archive IoskeleyMono "$IOSKELEY_URL" zip
install_archive IoskeleyMonoNL "$IOSKELEY_NL_URL" zip

fc-cache -f
