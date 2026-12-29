#!/bin/bash
set -e # end on fail

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sudo dnf install -y zsh git neovim fzf ripgrep fd-find gh gcc clang compiler-rt make gdb valgrind strace man-pages tree-sitter-cli xclip wl-clipboard

# the omz installer fails if omz is already there
if [ ! -d ~/.oh-my-zsh ]; then
    RUNZSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

mkdir -p ~/.oh-my-zsh/custom/themes ~/.config/clangd

# symlink, moving any real file or folder out of the way first
link() {
    if [ -e "$2" ] && [ ! -L "$2" ]; then
        mv "$2" "$2.bak.$(date +%s)"
    fi
    ln -sfn "$1" "$2"
}

link "$dir/nvim" ~/.config/nvim
link "$dir/.vimrc" ~/.vimrc
link "$dir/.zshrc" ~/.zshrc
link "$dir/.gitconfig" ~/.gitconfig
link "$dir/.gdbinit" ~/.gdbinit
link "$dir/.clang-format" ~/.clang-format
link "$dir/clangd/config.yaml" ~/.config/clangd/config.yaml
link "$dir/daniel.zsh-theme" ~/.oh-my-zsh/custom/themes/daniel.zsh-theme

chsh -s "$(command -v zsh)"
