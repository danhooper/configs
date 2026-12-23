#!/bin/bash
# Symlink dotfiles into $HOME and set up vim. Assumes macOS + Homebrew.
set -euo pipefail

MYDIR=$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )

# link <source> <target>: symlink, backing up anything already there
link() {
    local src=$1 dst=$2
    if [ -L "$dst" ]; then
        rm "$dst"
    elif [ -e "$dst" ]; then
        echo "Backing up $dst -> $dst.bak"
        mv "$dst" "$dst.bak"
    fi
    ln -s "$src" "$dst"
}

link "$MYDIR/vim"           ~/.vim      # vim reads ~/.vim/vimrc
# A ~/.vimrc would take precedence over ~/.vim/vimrc, so move it aside
if [ -L ~/.vimrc ]; then rm ~/.vimrc; elif [ -e ~/.vimrc ]; then mv ~/.vimrc ~/.vimrc.bak; fi
link "$MYDIR/bashrc"        ~/.bashrc
link "$MYDIR/bash_profile"  ~/.bash_profile
link "$MYDIR/gitconfig"     ~/.gitconfig
link "$MYDIR/git-prompt.sh" ~/.git-prompt.sh

# fzf + ripgrep for fuzzy finding; node for many language servers
brew install vim fzf ripgrep node

# Bootstraps vim-plug and installs plugins
vim -N -es -u ~/.vim/vimrc -i NONE -c 'PlugInstall --sync' -c 'qa!' || true

echo "Done. Open a file in vim and run :LspInstallServer to add a language server."
