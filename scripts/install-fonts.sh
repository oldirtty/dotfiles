#!/usr/bin/env bash
# scripts/install-fonts.sh
set -euo pipefail

FONT_DIR="$HOME/.local/share/fonts"
NERD_SYMBOLS_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz"
ARIMO_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/Arimo.tar.xz"
MONASPACE_URL="https://github.com/githubnext/monaspace/releases/download/v1.400/monaspace-static-v1.400.zip"
PROTOSEVKA_URL="https://github.com/oldirtty/Protosevka/releases/download/v1.0.0/Protosevka.zip"
OLDSCHOOL_URL="https://int10h.org/oldschool-pc-fonts/download/oldschool_pc_font_pack_v2.2_linux.zip"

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
install_archive Monaspace "$MONASPACE_URL" zip
install_archive OldschoolPC "$OLDSCHOOL_URL" zip 'PxPlus_*'
install_archive Protosevka "$PROTOSEVKA_URL" zip

fc-cache -f
