# plugins.zsh
# zinit setup
declare -A ZINIT
ZINIT[ZCOMPDUMP_PATH]="$HOME/.cache/zsh/.zcompdump"
ZINIT[COMPINIT_OPTS]="-u"
fpath=(~/.cache/zsh/completions $fpath)

ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
[[ ! -d $ZINIT_HOME/.git ]] && git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
source "${ZINIT_HOME}/zinit.zsh"

zi snippet OMZP::sudo
zi snippet OMZP::dotenv
zi snippet OMZP::extract
zi snippet OMZP::colored-man-pages
zi snippet OMZP::command-not-found
zi snippet OMZL::key-bindings.zsh

zi light Aloxaf/fzf-tab

# CLI tools installed via system package manager
# (loaded after OMZL::key-bindings.zsh so ^R and ^F bindings are not overwritten)
if (( $+commands[fzf] )); then
  source <(fzf --zsh)
  bindkey '^F' fzf-file-widget
fi

if (( $+commands[atuin] )); then
  eval "$(atuin init zsh --disable-up-arrow)"
fi

if (( $+commands[starship] )); then
  eval "$(starship init zsh)"
fi

# Load autosuggestions synchronously so Turbo Mode never leaks its plugin directory as PWD
zi lucid for \
  atload"_zsh_autosuggest_start" \
    zsh-users/zsh-autosuggestions

# TurboMode
zi lucid wait for \
  blockf \
    zsh-users/zsh-completions \
  atload'source "$ZDOTDIR/colors.zsh"' atinit'zicompinit; zicdreplay' \
    zdharma-continuum/fast-syntax-highlighting

# Recover automatically if PWD was deleted or inherited from a zinit plugin folder
if [[ ! -d "$PWD" || "$PWD" == "${XDG_DATA_HOME:-$HOME/.local/share}/zinit/"* ]]; then
  builtin cd "$HOME"
fi

ZSH_AUTOSUGGEST_ACCEPT_WIDGETS=(end-of-line)
ZSH_AUTOSUGGEST_PARTIAL_ACCEPT_WIDGETS=()

zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:*' fzf-flags --bind=right:ignore
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' menu no
zstyle ':completion:*:messages' format ' %F{yellow}--- %d ---%f'
zstyle ':fzf-tab:complete:(cd|z):*' fzf-preview 'eza -1 --all --color=always $realpath'
