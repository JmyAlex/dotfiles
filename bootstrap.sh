#!/bin/bash

#turn on exit on error
set -e

declare -a MY_STUFF=(
    wireshark
    vlc
    tmux
    htop
    git
    mc
    ssh
    fortune
    cowsay
    highlight
    atool
    curl
    fish
)

declare -a DEV_PACK=(
    build-essential
    gcc
    make
    cmake
    meld
    picocom
    vlan
    wget
    unzip
    gcc-multilib
    valgrind
)

# procs
# eza
# bat
# duf
# ripgrep
# fd-find
# sd
# git-delta
# htop
# iotop
# atop
# openfortivpn
# cargo vivid
# yazi
# tldr
# flux-markdown
# lazygit
# btop
# zoxide
# atuin

# television/tv
# tuxedo

declare -a BREW_LIST=(
    bat
    eza
    fd
    fish
    fzf
    midnight-commander
    neovim
    node
    cmake
    ripgrep
    sd
    starship
    tldr
    tmux
    tree-sitter-cli
    vivid
)

declare -a BREW_CASK=(
    maccy
)

# update / upgrade
sudo apt-get update
sudo apt-get -y upgrade

echo "Installing packages..."
sudo apt-get install -y ${MY_STUFF[@]}
sudo apt-get install -y ${DEV_PACK[@]}

#TODO Change user after sudo!!!

echo "Configuration..."

mkdir -p $HOME/bin
mkdir -p $HOME/Github
mkdir -p $HOME/.config/nvim

echo "Clonning github repos..."

git clone https://github.com/JmyAlex/dotfiles.git $HOME/Github/dotfiles

#FIXME install font https://github.com/belluzj/fantasque-sans

#install fzf
git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf && ~/.fzf/install

#make backups
mv ~/.bashrc ~/.bashrc_default_backup
mv ~/.profile ~/.profile_default_backup

echo "Symlinking dot files..."

ln -s ~/Github/dotfiles/.rgignore ~/.rgignore
ln -s ~/Github/dotfiles/.gitconfig ~/.gitconfig

ln -s ~/Github/dotfiles/.bashrc ~/.bashrc
ln -s ~/Github/dotfiles/.profile ~/.profile
ln -s ~/Github/dotfiles/.inputrc ~/.inputrc

ln -s ~/Github/dotfiles/.config/fish/config.fish ~/.config/fish/config.fish
ln -s ~/Github/dotfiles/.clang-format ~/.clang-format
ln -s ~/Github/dotfiles/.config/starship.toml ~/.config/starship.toml
ln -s ~/Github/dotfiles/.config/tmux ~/.config/tmux
ln -s ~/Github/dotfiles/.config/stylua ~/.config/stylua

# tmux plugins (gitignored, lives inside the symlinked config dir)
git clone https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm

mkdir -p $HOME/.local/share/mc/skins && cd $HOME/.local/share/mc/skins && git clone https://github.com/catppuccin/mc.git && ln -s -f ./mc/catppuccin.ini .

#wireshark without sudo
sudo dpkg-reconfigure wireshark-common
sudo usermod -a -G wireshark `whoami`
sudo usermod -a -G dialout `whoami`

#change default shell
chsh -s `which fish`
