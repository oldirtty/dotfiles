#!/usr/bin/env bash
# scripts/install-fonts.sh
set -euo pipefail

FONT_DIR="$HOME/.local/share/fonts"
NERD_SYMBOLS_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz"
ARIMO_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/Arimo.tar.xz"
FIRACODE_URL="https://github.com/tonsky/FiraCode/releases/download/6.2/Fira_Code_v6.2.zip"
MONASPACE_URL="https://github.com/githubnext/monaspace/releases/download/v1.400/monaspace-static-v1.400.zip"
PROTOSEVKA_URL="https://github.com/oldirtty/Protosevka/releases/download/v1.0.0/Protosevka.zip"
SF_PRO_URL="https://github.com/sahibjotsaggu/San-Francisco-Pro-Fonts/archive/HEAD.tar.gz"
SERGAMON_URL="https://github.com/sgmonda/sergamon/releases/download/v2.2.3"

mkdir -p "$FONT_DIR"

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

install_archive NerdFontsSymbolsOnly "$NERD_SYMBOLS_URL" J
install_archive Arimo "$ARIMO_URL" J
install_archive FiraCode "$FIRACODE_URL" zip
install_archive Monaspace "$MONASPACE_URL" zip
install_archive Protosevka "$PROTOSEVKA_URL" zip
install_archive SanFranciscoPro "$SF_PRO_URL"
install_raw_files Sergamon "$SERGAMON_URL" Sergamon.ttf

fc-cache -f
