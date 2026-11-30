#!/usr/bin/env bash
#
# Bootstrap a macOS, Ubuntu or Fedora machine from this dotfiles repo:
#   1. install packages
#   2. link the configs into $HOME with GNU stow
#   3. post-install setup (tmux plugin manager, bat theme cache, mc skin, groups, login shell)
#
# Usage:
#   git clone https://github.com/JmyAlex/dotfiles.git ~/Github/dotfiles
#   ~/Github/dotfiles/bootstrap.sh [-y] [-l]
#
# Safe to re-run. Anything in the way of a link is moved to ~/.dotfiles-backup/<timestamp>/.
# Must stay compatible with bash 3.2 (/bin/bash on a clean macOS).

set -o errexit -o nounset -o pipefail

# -----------------------------------------------------------------------------
# Packages
# -----------------------------------------------------------------------------

# Casks are installed together with the formulae.
# "user/tap/name" entries are tapped and trusted before install.
PKGS_MACOS=(
    fish starship zoxide atuin fzf bat eza fd sd procs duf ripgrep tlrc tmux vivid yazi btop htop
    leaf-markdown-viewer midnight-commander neovim tree-sitter-cli worktrunk jq yq stow
    git git-delta lazygit modem-dev/tap/hunk
    gcc cmake ninja llvm picocom wget node tokei uncrustify ansible
    fortune cowsay highlight atool
    meld wireshark-app vlc maccy xykong/tap/flux-markdown
)

# On Linux, Neovim, tree-sitter and starship come from upstream releases (see below)
PKGS_UBUNTU=(
    fish zoxide atuin fzf bat eza fd-find sd procs duf ripgrep tealdeer tmux vivid btop htop
    mc jq yq stow
    git git-delta lazygit
    build-essential gcc-multilib gcc make cmake ninja-build llvm clang clangd lld valgrind
    ssh picocom wget curl ca-certificates unzip nodejs npm tokei uncrustify ansible
    meld wireshark vlc
    fortune-mod cowsay highlight atool
)

PKGS_FEDORA=(
    fish zoxide atuin fzf bat eza fd-find procs duf ripgrep tldr tmux btop htop
    mc jq yq stow
    git git-delta lazygit
    gcc gcc-c++ make cmake ninja-build llvm clang clang-tools-extra lld valgrind
    openssh-clients openssh-server picocom wget curl unzip nodejs nodejs-npm tokei uncrustify ansible
    meld wireshark vlc
    fortune-mod cowsay highlight atool
)

# Repo paths that are never linked into $HOME
STOW_SKIP=(.git .gitignore .legacy .DS_Store bootstrap.sh .config/tmux/plugins)

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------

DOTFILES=$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
LOCAL_BIN="$HOME/.local/bin"
export PATH="$LOCAL_BIN:$PATH"
ASSUME_YES=0
LINKS_ONLY=0
BACKED_UP=0
OS="" PKG_MGR="" OS_PRETTY=""

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

section() { printf '\n==> %s\n' "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}
has() { command -v "$1" >/dev/null 2>&1; }

# ask "question" y|n -> returns 0 for yes. With -y the default answer is taken.
ask() {
    local reply="" hint="[y/N]"
    if [ "$2" = y ]; then hint="[Y/n]"; fi
    if [ "$ASSUME_YES" -eq 0 ]; then read -r -p "$1 $hint " reply || true; fi
    case ${reply:-$2} in
        [Yy]*) return 0 ;;
        *) return 1 ;;
    esac
}

usage() {
    cat <<USAGE
Usage: $0 [options]

Install packages and link the configs from this dotfiles repo into \$HOME.

Options:
  -y, --yes         don't ask, use the default answers
  -l, --links-only  only link the configs
  -h, --help        show this help
USAGE
}

detect_os() {
    case $(uname -s) in
        Darwin) OS=macos PKG_MGR=brew OS_PRETTY="macOS $(sw_vers -productVersion)" ;;
        Linux)
            [ -r /etc/os-release ] || die "cannot detect Linux distribution (/etc/os-release missing)"
            # shellcheck disable=SC1091
            . /etc/os-release
            OS_PRETTY=${PRETTY_NAME:-$ID}
            case " ${ID:-} ${ID_LIKE:-} " in
                *" fedora "*) OS=fedora PKG_MGR=dnf ;;
                *" ubuntu "* | *" debian "*) OS=ubuntu PKG_MGR=apt ;;
                *) die "unsupported distribution: $OS_PRETTY (supported: Ubuntu, Fedora)" ;;
            esac
            ;;
        *) die "unsupported OS: $(uname -s)" ;;
    esac
}

# -----------------------------------------------------------------------------
# Package installation
# -----------------------------------------------------------------------------

brew_shellenv() {
    local b
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$b" ]; then
            eval "$("$b" shellenv)"
            return 0
        fi
    done
    return 1
}

# Homebrew also installs the Xcode Command Line Tools (git, make, clang)
ensure_homebrew() {
    has brew || brew_shellenv || {
        info "installing Homebrew"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        brew_shellenv || die "Homebrew installed but brew was not found"
    }
}

# Tap and trust third-party "user/tap/name" entries. brew trust doesn't check
# whether a name is a formula or a cask, so each one is trusted as both.
trust_taps() {
    local pkg
    for pkg in "$@"; do
        case $pkg in
            */*/*)
                if ! { brew tap "${pkg%/*}" && brew trust --formula "$pkg" && brew trust --cask "$pkg"; }; then
                    warn "could not trust $pkg"
                fi
                ;;
        esac
    done
}

# Installs only packages with an install candidate, so one missing in this release
# (e.g. atuin before Ubuntu 25.04) doesn't fail the whole install
apt_install() {
    local pkg avail=() missing=()
    sudo apt-get update || return 1
    for pkg in "$@"; do
        case $(LC_ALL=C apt-cache policy "$pkg" 2>/dev/null) in
            *"Candidate: (none)"*) missing+=("$pkg") ;;
            *"Candidate: "*) avail+=("$pkg") ;;
            *) missing+=("$pkg") ;;
        esac
    done
    [ ${#missing[@]} -eq 0 ] || warn "not available in $OS_PRETTY, skipped: ${missing[*]}"
    [ ${#avail[@]} -eq 0 ] || sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "${avail[@]}"
}

pkg_install() {
    case $PKG_MGR in
        brew) ensure_homebrew && brew install "$@" ;;
        apt) apt_install "$@" ;;
        dnf) sudo dnf install -y --skip-unavailable "$@" ;;
    esac
}

# Latest upstream releases for Linux, where distro packages are missing or too old
# (the Neovim config needs >= 0.12, nvim-treesitter needs tree-sitter >= 0.26.1)
linux_arch() {
    case $(uname -m) in
        x86_64 | amd64) echo x86_64 ;;
        aarch64 | arm64) echo arm64 ;;
        *) return 1 ;;
    esac
}

install_neovim() {
    local arch opt="$HOME/.local/opt"
    arch=$(linux_arch) || return 1
    info "installing latest Neovim into ~/.local/opt"
    curl -fsSL "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$arch.tar.gz" -o "$TMP_DIR/nvim.tar.gz" &&
        rm -rf "$opt/nvim-linux-$arch" &&
        mkdir -p "$opt" &&
        tar -xzf "$TMP_DIR/nvim.tar.gz" -C "$opt" &&
        ln -sfn "$opt/nvim-linux-$arch/bin/nvim" "$LOCAL_BIN/nvim"
}

install_tree_sitter() {
    local arch
    arch=$(linux_arch) || return 1
    if [ "$arch" = x86_64 ]; then arch=x64; fi
    info "installing latest tree-sitter CLI into ~/.local/bin"
    curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-$arch.gz" -o "$TMP_DIR/ts.gz" &&
        gunzip -c "$TMP_DIR/ts.gz" >"$LOCAL_BIN/tree-sitter" &&
        chmod +x "$LOCAL_BIN/tree-sitter"
}

install_starship() {
    info "installing starship into ~/.local/bin"
    curl -fsSL https://starship.rs/install.sh -o "$TMP_DIR/starship.sh" &&
        sh "$TMP_DIR/starship.sh" --yes --bin-dir "$LOCAL_BIN"
}

install_packages() {
    section "Installing packages"
    case $OS in
        macos)
            ensure_homebrew
            trust_taps "${PKGS_MACOS[@]}"
            pkg_install "${PKGS_MACOS[@]}" || warn "some packages failed to install"
            ;;
        ubuntu)
            # Lets the wireshark group capture packets, without an interactive dialog
            echo "wireshark-common wireshark-common/install-setuid boolean true" | sudo debconf-set-selections
            pkg_install "${PKGS_UBUNTU[@]}" || warn "some packages failed to install"
            ;;
        fedora) pkg_install "${PKGS_FEDORA[@]}" || warn "some packages failed to install" ;;
    esac
    if [ "$OS" != macos ]; then
        install_neovim || warn "installing Neovim failed"
        install_tree_sitter || warn "installing tree-sitter failed"
        install_starship || warn "installing starship failed"
    fi
}

# -----------------------------------------------------------------------------
# Links
# -----------------------------------------------------------------------------

is_skipped() {
    local s
    for s in "${STOW_SKIP[@]}"; do
        if [ "$1" = "$s" ] || [ "${1##*/}" = "$s" ]; then return 0; fi
    done
    return 1
}

# Stow refuses to replace files it doesn't own. Links into the repo (stow's own,
# or absolute ones from an older setup) are removed and recreated by stow;
# anything else is moved to the backup dir.
clear_target() {
    local rel=$1 dest="$HOME/$1"
    if [ -L "$dest" ] && [ "$dest" -ef "$DOTFILES/$rel" ]; then
        rm "$dest"
    elif [ -e "$dest" ] || [ -L "$dest" ]; then
        mkdir -p "$(dirname "$BACKUP_DIR/$rel")"
        mv "$dest" "$BACKUP_DIR/$rel"
        info "backed up ~/$rel"
        BACKED_UP=1
    fi
}

link_configs() {
    local path rel s ignores=()
    shopt -s dotglob nullglob
    mkdir -p "$HOME/.config"
    for path in "$DOTFILES"/* "$DOTFILES"/.config/* "$DOTFILES"/.config/*/*; do
        rel=${path#"$DOTFILES"/}
        if [ "$rel" = .config ] || is_skipped "$rel"; then continue; fi
        if [ -d "$path" ] && [ "${rel%/*}" = .config ]; then
            # A real directory per app, so files the app writes there
            # (fish_variables, lazy-lock.json, tmux plugins) stay out of the repo
            if [ -L "$HOME/$rel" ]; then clear_target "$rel"; fi
            mkdir -p "$HOME/$rel"
        else
            clear_target "$rel"
        fi
    done
    shopt -u dotglob nullglob

    for s in "${STOW_SKIP[@]}"; do ignores+=("--ignore=(^|/)${s//./\\.}\$"); done
    stow --restow --dir="$DOTFILES" --target="$HOME" "${ignores[@]}" .
    if [ "$BACKED_UP" -eq 1 ]; then info "backups: $BACKUP_DIR"; fi
}

# -----------------------------------------------------------------------------
# Post-install setup
# -----------------------------------------------------------------------------

post_install() {
    section "Post-install setup"

    # Ubuntu ships bat and fd as batcat and fdfind
    if [ "$OS" = ubuntu ]; then
        if has batcat && ! has bat; then ln -sfn "$(command -v batcat)" "$LOCAL_BIN/bat"; fi
        if has fdfind && ! has fd; then ln -sfn "$(command -v fdfind)" "$LOCAL_BIN/fd"; fi
    fi

    # tmux plugin manager; plugins are installed from tmux with prefix + I
    if has tmux && [ ! -d "$HOME/.config/tmux/plugins/tpm" ]; then
        info "installing tmux plugin manager"
        git clone --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.config/tmux/plugins/tpm" ||
            warn "cloning tpm failed"
    fi

    # bat only sees custom themes (Catppuccin) after rebuilding its cache
    if has bat; then bat cache --build || warn "bat cache --build failed"; fi

    # Midnight Commander Catppuccin skin
    local skins="$HOME/.local/share/mc/skins"
    if has mc && [ ! -d "$skins/mc" ]; then
        info "installing Midnight Commander Catppuccin skin"
        mkdir -p "$skins"
        if git clone --depth 1 https://github.com/catppuccin/mc.git "$skins/mc"; then
            ln -sfn "$skins/mc/catppuccin.ini" "$skins/catppuccin.ini"
        else
            warn "installing the mc skin failed"
        fi
    fi

    # Packet capture without sudo (wireshark) and serial ports (picocom)
    if [ "$OS" != macos ]; then
        local group user
        user=$(id -un)
        for group in wireshark dialout; do
            case " $(id -nG) " in *" $group "*) continue ;; esac
            if getent group "$group" >/dev/null; then
                info "adding $user to group $group (takes effect after re-login)"
                sudo usermod -aG "$group" "$user"
            fi
        done
    fi
}

change_login_shell() {
    local fish_path
    fish_path=$(command -v fish) || {
        warn "fish is not installed, login shell not changed"
        return 0
    }
    if [ "${SHELL:-}" = "$fish_path" ]; then return 0; fi
    # chsh only accepts shells listed in /etc/shells (Homebrew's fish is not)
    if ! grep -qx "$fish_path" /etc/shells; then
        echo "$fish_path" | sudo tee -a /etc/shells >/dev/null
    fi
    chsh -s "$fish_path" || warn "chsh failed, run: chsh -s $fish_path"
}

# -----------------------------------------------------------------------------
# Main
# -----------------------------------------------------------------------------

main() {
    while [ $# -gt 0 ]; do
        case $1 in
            -y | --yes) ASSUME_YES=1 ;;
            -l | --links-only) LINKS_ONLY=1 ;;
            -h | --help)
                usage
                exit 0
                ;;
            *)
                usage >&2
                exit 2
                ;;
        esac
        shift
    done

    [ "$(id -u)" -ne 0 ] || die "run as your regular user, sudo is used where needed"
    detect_os
    section "Bootstrapping $OS_PRETTY from $DOTFILES"

    local do_packages=0 do_shell=0
    if [ "$LINKS_ONLY" -eq 0 ]; then
        if ask "Install packages?" y; then do_packages=1; fi
        if ask "Make fish the login shell?" n; then do_shell=1; fi
    fi

    mkdir -p "$HOME/bin" "$LOCAL_BIN"
    if [ "$do_packages" -eq 1 ]; then install_packages; fi
    if ! has stow; then
        section "Installing stow"
        pkg_install stow || true
        has stow || die "stow is required to link the configs"
    fi

    section "Linking configs"
    link_configs

    if [ "$LINKS_ONLY" -eq 0 ]; then
        post_install
        if [ "$do_shell" -eq 1 ]; then change_login_shell; fi
        info "start tmux and press prefix + I to install tmux plugins"
    fi
}

main "$@"
