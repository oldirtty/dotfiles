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

# system setup
"$HOME/.dotfiles/scripts/install-keyd.sh"

# home setup
run_once "$HOME/.dotfiles/scripts/install-fonts.sh"
run_once "$HOME/.dotfiles/scripts/install-macos-cursor.sh"
run_once "$HOME/.dotfiles/scripts/install-mpv-shaders.sh"
