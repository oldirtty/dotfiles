# aliases.zsh
alias cd='z'
alias ls='eza --group-directories-first --color=auto --icons=never'
alias lsa='ls -A'
alias ll='ls -l'
alias la='ls -lA'
alias eza='eza --icons --group-directories-first'
alias tree='eza --tree --icons=never --git-ignore'
alias open='xdg-open'

alias vidir='VISUAL="hx" vidir'
alias lzg="lazygit"
alias omp="oh-my-posh"
alias fastfetch='fastfetch --color-title "$NOCTALIA_ACCENT" --color-keys "$NOCTALIA_ACCENT" --logo-color-9 "$NOCTALIA_ACCENT"'
alias sysfetch='fastfetch -c neofetch.jsonc --logo-type none --color-keys "$NOCTALIA_ACCENT"'
alias ff='fastfetch'

# Global aliases
alias -g ...='../..'
alias -g ....='../../..'
alias -g .....='../../../..'
alias -g -- --help='--help 2>&1 | bat --language=help --style=plain'
alias -g C='| wl-copy'
alias -g H='| head'
alias -g T='| tail'
alias -g G='| grep'
alias -g L="| less"
alias -g NE="2> /dev/null"
alias -g NUL="> /dev/null 2>&1"
