#!/bin/bash

#turn on exit on error
set -e

declare -a OPTIONAL=(
    fortune
    cowsay
    highlight
    atool
)

declare -a DEVELOPMENT=(
    build-essential
    gcc-multilib
    gcc
    ssh
    make
    cmake
    ninja
    meld
    picocom
    wget
    curl
    unzip
    node
    valgrind
    wireshark
    vlc
    tokei
    uncrustify
    ansible
    llwm
)

declare -a SHELL=(
    fish
    starship
    zoxide
    atuin
    fzf
    bat
    eza
    fd
    sd
    procs
    duf
    ripgrep
    tldr
    tmux
    vivid
    yazi
    btop
    htop
    leaf-markdown-viewer
    midnight-commander
    neovim
    tree-sitter-cli
    worktrunk
    jq
    yq
)

declare -a GIT=(
    git
    git-delta
    lazygit
    hunk
)

# iotop
# atop
# television/tv
# tuxedo

declare -a BREW_CASK=(
    maccy
    flux-markdown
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
