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
run_once "$HOME/.dotfiles/scripts/install-gtk-settings.sh"
run_once "$HOME/.dotfiles/scripts/install-mpv-shaders.sh"

# noctalia-plus: rebuild only when the binary is missing or the source changed
noctalia_plus_src="$HOME/.dotfiles/scripts/noctalia-plus.cpp"
noctalia_plus_bin="$HOME/.bin/noctalia-plus"
if [[ ! -x "$noctalia_plus_bin" || "$noctalia_plus_src" -nt "$noctalia_plus_bin" ]]; then
  mkdir -p "$HOME/.bin"
  g++ -std=c++20 -O2 -pthread "$noctalia_plus_src" -o "$noctalia_plus_bin"
  "$noctalia_plus_bin" --clear-cache
fi

echo "[NOCTALIA] Apply templates"
noctalia msg templates-apply &> /dev/null
echo "[NOCTALIA] Reload config"
noctalia msg config-reload &> /dev/null
