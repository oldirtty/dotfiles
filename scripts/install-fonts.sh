#!/usr/bin/env bash
# scripts/install-fonts.sh
set -euo pipefail

FONT_DIR="$HOME/.local/share/fonts"
LOCAL_FONT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/fonts"
NERD_SYMBOLS_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz"
ARIMO_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Arimo.tar.xz"
LILEX_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Lilex.tar.xz"
BIGBLUE_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/BigBlueTerminal.tar.xz"
EDLOMONO_URL="https://github.com/oldirtty/EdloMono/releases/latest/download/EdloMono.zip"

mkdir -p "$FONT_DIR"

# install_archive <name> <url> [format: z|J|zip] [file name glob, default: all]
install_archive() {
  local name="$1" url="$2" comp="${3:-z}" pattern="${4:-*}"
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
  find "$tmp_extract" -type f \( -iname '*.ttf' -o -iname '*.otf' \) -iname "$pattern" -exec cp {} "$tmp_dest"/ \;
  rm -rf "$tmp_extract"

  if [ -z "$(ls -A "$tmp_dest")" ]; then
    rm -rf "$tmp_dest"
    echo "Error: no font files found for $name" >&2
    return 1
  fi

  chmod 755 "$tmp_dest"
  mv "$tmp_dest" "$dest"
}

install_archive NerdFontsSymbolsOnly "$NERD_SYMBOLS_URL" J
install_archive Arimo "$ARIMO_URL" J
install_archive Lilex "$LILEX_URL" J
install_archive BigBlueTerminal "$BIGBLUE_URL" J
install_archive EdloMono "$EDLOMONO_URL" zip

if [ -d "$LOCAL_FONT_DIR" ]; then
  find "$FONT_DIR" -maxdepth 1 -type f \( -iname '*.ttf' -o -iname '*.otf' \) -delete
  find "$LOCAL_FONT_DIR" -maxdepth 1 -type f \( -iname '*.ttf' -o -iname '*.otf' \) -exec cp {} "$FONT_DIR"/ \;
fi

fc-cache -f
