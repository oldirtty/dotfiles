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
if command -v fzf &> /dev/null; then
  source <(fzf --zsh)
  bindkey '^F' fzf-file-widget
fi

# Atuin via zinit (GitHub Releases)
zinit ice as"command" from"gh-r" \
  bpick"atuin-x86_64-unknown-linux-gnu.tar.gz" \
  mv"atuin*/atuin -> atuin" \
  atclone"./atuin init zsh --disable-up-arrow > init.zsh" \
  atpull"%atclone" \
  src"init.zsh"
zinit light atuinsh/atuin

# oh-my-posh via zinit (GitHub Releases)
zinit ice as"command" from"gh-r" \
  bpick"posh-linux-amd64" \
  mv"posh-linux-amd64 -> oh-my-posh" \
  atclone"./oh-my-posh init zsh --config ~/.config/oh-my-posh/config.toml > init.zsh" \
  atpull"%atclone" \
  src"init.zsh"
zinit light JanDeDobbeleer/oh-my-posh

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
