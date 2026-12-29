export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="daniel"

# load nvm on first use instead of every startup
# nvim is listed so mason and lsp servers can find node
zstyle ':omz:plugins:nvm' lazy yes
zstyle ':omz:plugins:nvm' lazy-cmd nvim

plugins=(git fzf nvm)

source $ZSH/oh-my-zsh.sh
[ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"

unsetopt auto_cd

if [[ -n $WAYLAND_DISPLAY ]]; then
    alias copy="wl-copy"
else
    alias copy="xclip -selection clipboard"
fi

alias clang="clang -std=c11 -Wall -Wextra -Wpedantic"

# leak check for a program built without sanitizers
alias vg="valgrind --leak-check=full --track-origins=yes"

bindkey "^S" undefined-key

HISTSIZE=10000
SAVEHIST=10000
HISTFILE=~/.zsh_history
setopt hist_ignore_dups
setopt share_history

alias vim="echo 'use nvim!'"
