#!/usr/bin/env bash
# .dotter/post_deploy.sh
set -euo pipefail

STATE="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/run_once"
mkdir -p "$STATE"

run_once() {
  local script="$1" id
  id=$(sha256sum "$script" | cut -d' ' -f1)
  [ -e "$STATE/$id" ] && return
  "$script"
  touch "$STATE/$id"
}

# home setup
run_once "$HOME/.dotfiles/scripts/install-icons.sh"
run_once "$HOME/.dotfiles/scripts/install-cursor.sh"
run_once "$HOME/.dotfiles/scripts/install-mpv-shaders.sh"

# cibo: rebuild only when the binary is missing or the source changed
cibo_src="$HOME/.dotfiles/scripts/cibo-icon-theme.cpp"
cibo_bin="$HOME/.bin/cibo-icon-theme"
if [[ ! -x "$cibo_bin" || "$cibo_src" -nt "$cibo_bin" ]]; then
  mkdir -p "$HOME/.bin"
  g++ -std=c++20 -O2 -pthread "$cibo_src" -o "$cibo_bin"
  "$cibo_bin" --clear-cache
fi

echo "[POLLEN] Apply templates"
pollen-msg templates-apply &> /dev/null
echo "[POLLEN] Reload config"
pollen-msg config-reload &> /dev/null
