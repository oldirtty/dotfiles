#!/usr/bin/env bash
set -euo pipefail

ACCENT_FILE="${1:-$HOME/.cache/noctalia/accent.hex}"
COLOR_INDEX=137

[[ -r "$ACCENT_FILE" ]] || exit 0
hex=$(<"$ACCENT_FILE")
[[ -n "$hex" ]] || exit 0

for tty in /dev/pts/[0-9]*; do
  if [[ -w "$tty" ]]; then
    printf '\033]4;%s;%s\007' "$COLOR_INDEX" "$hex" > "$tty" 2>/dev/null || true
  fi
done

if command -v tmux >/dev/null 2>&1; then
  while IFS= read -r ctty; do
    if [[ -w "$ctty" ]]; then
      printf '\033]4;%s;%s\007' "$COLOR_INDEX" "$hex" > "$ctty" 2>/dev/null || true
    fi
  done < <(tmux list-clients -F '#{client_tty}' 2>/dev/null || true)
fi
