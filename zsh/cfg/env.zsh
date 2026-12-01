# env.zsh
typeset -U path PATH
export EDITOR=hx
export VISUAL="$EDITOR"

export ATUIN_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/atuin"
export GNOME_KEYRING_CONTROL="$XDG_RUNTIME_DIR/keyring"
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/keyring/ssh"
export TIMEFMT=$'\nreal\t%E\nuser\t%U\nsys\t%S'

# Paths
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.cargo:$PATH"
export PATH="/usr/lib64/ccache:$PATH"

# Sync terminal palette index 137 with Noctalia accent color
if [[ -o interactive && -r ~/.cache/noctalia/accent.hex ]]; then
  _accent=$(<~/.cache/noctalia/accent.hex)
  if [[ -n "$TMUX" ]]; then
    printf '\ePtmux;\e\e]4;137;%s\a\e\\' "$_accent"
  else
    printf '\e]4;137;%s\a' "$_accent"
  fi
  unset _accent
fi
export FZF_DEFAULT_OPTS="--color=hl:137,hl+:137,pointer:137"

# Window title
precmd() {
  print -Pn "\e]2;%n@%m:%~\a"
}
