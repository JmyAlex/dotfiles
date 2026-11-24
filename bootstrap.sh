#!/usr/bin/env bash
# shellcheck disable=SC2034 # the PKGS_* lists are read indirectly by load_list
#
# Bootstrap a clean macOS, Ubuntu or Fedora machine:
#   1. install packages (asks y/n for every package list)
#   2. symlink the configs from this repo into $HOME
#   3. post-install setup (tmux plugin manager, bat theme cache, groups, login shell)
#
# Usage:
#   ./bootstrap.sh [-y] [-n] [-l]
#   bash <(curl -fsSL https://raw.githubusercontent.com/JmyAlex/dotfiles/master/bootstrap.sh)
#
# Safe to re-run: existing correct links are left alone, anything else in the way
# is moved to ~/.dotfiles-backup/<timestamp>/.
#
# Must stay compatible with bash 3.2 (/bin/bash on a clean macOS): no associative
# arrays, no mapfile, no ${var,,}, and empty arrays are guarded under `set -u`.

set -o errexit -o nounset -o pipefail

REPO_URL="https://github.com/JmyAlex/dotfiles.git"
USER=${USER:-$(id -un)}

# -----------------------------------------------------------------------------
# Package lists
#
# Entry format: "name|brew|apt|dnf"
#   empty field  -> same as name
#   "-"          -> not available on that OS, skipped
#   "a b"        -> several packages
#   "cask:x"     -> Homebrew cask
#   "user/tap/x" -> formula/cask from a third-party tap (tapped and trusted on install)
#   "@x"         -> custom installer function install_x (see below)
#
# On Ubuntu/Fedora a package missing in the running release (e.g. atuin on
# Ubuntu 24.04) is detected at install time and reported instead of failing.
# -----------------------------------------------------------------------------

PKGS_SHELL=(
    "fish"
    "starship||@starship|@starship" # not packaged for Fedora / Ubuntu < 25.04
    "zoxide"
    "atuin"
    "fzf"
    "bat" # Ubuntu installs it as batcat, a bat link is created in ~/.local/bin
    "eza"
    "fd||fd-find|fd-find" # Ubuntu installs it as fdfind, an fd link is created
    "sd|||-"
    "procs"
    "duf"
    "ripgrep"
    "tldr|tlrc|tealdeer|tldr"
    "tmux"
    "vivid|||-"
    "yazi||-|-"
    "btop"
    "htop"
    "leaf-markdown-viewer||-|-"
    "midnight-commander||mc|mc"
    "neovim||@neovim|@neovim"                            # config needs >= 0.12, distros ship older
    "tree-sitter-cli||@tree_sitter_cli|@tree_sitter_cli" # nvim-treesitter needs >= 0.26.1
    "worktrunk||-|-"
    "jq"
    "yq"
)

PKGS_GIT=(
    "git"
    "git-delta"
    "lazygit"
    "hunk|modem-dev/tap/hunk|-|-"
)

PKGS_DEVELOPMENT=(
    "build-essential|-|build-essential|gcc-c++ make"
    "gcc-multilib|-|gcc-multilib|-"
    "gcc"
    "make|-||"
    "cmake"
    "ninja||ninja-build|ninja-build"
    "llvm||llvm clang clangd lld|llvm clang clang-tools-extra lld"
    "valgrind|-||"
    "ssh|-|ssh|openssh-clients openssh-server"
    "picocom"
    "wget"
    "curl|-||"
    "unzip|-||"
    "node||nodejs npm|nodejs nodejs-npm"
    "tokei"
    "uncrustify"
    "ansible"
    "meld|cask:meld||"
    "wireshark|cask:wireshark-app||"
    "vlc|cask:vlc||"
)

PKGS_OPTIONAL=(
    "fortune||fortune-mod|fortune-mod"
    "cowsay"
    "highlight"
    "atool"
)

PKGS_MACOS_APPS=(
    "maccy|cask:maccy|-|-"
    "flux-markdown|cask:xykong/tap/flux-markdown|-|-"
)

# "array name:description", in install order
PACKAGE_LISTS=(
    "PKGS_SHELL:shell tools"
    "PKGS_GIT:git tools"
    "PKGS_DEVELOPMENT:development tools"
    "PKGS_OPTIONAL:optional extras"
    "PKGS_MACOS_APPS:macOS apps"
)

# Repo entries that are never linked (gitignored paths are skipped too)
LINK_EXCLUDE=".git .gitignore .gitmodules .legacy .config .DS_Store bootstrap.sh README.md LICENSE"

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------

ASSUME_YES=0
DRY_RUN=0
LINKS_ONLY=0
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

if [ -t 1 ]; then
    C_BLUE=$'\033[1;34m' C_YELLOW=$'\033[1;33m' C_RED=$'\033[1;31m' C_DIM=$'\033[2m' C_OFF=$'\033[0m'
else
    C_BLUE="" C_YELLOW="" C_RED="" C_DIM="" C_OFF=""
fi

section() { printf '\n%s==> %s%s\n' "$C_BLUE" "$*" "$C_OFF"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '%sWARN:%s %s\n' "$C_YELLOW" "$C_OFF" "$*" >&2; }
die() {
    printf '%sERROR:%s %s\n' "$C_RED" "$C_OFF" "$*" >&2
    exit 1
}
has() { command -v "$1" >/dev/null 2>&1; }

# Run a command, or only print it with --dry-run
run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '%s  +' "$C_DIM"
        printf ' %q' "$@"
        printf '%s\n' "$C_OFF"
    else
        "$@"
    fi
}

# ask "question" [default y|n] -> returns 0 for yes.
# Reads from /dev/tty so it also works when the script is piped into bash.
ask() {
    local question=$1 default=${2:-y} hint reply
    if [ "$ASSUME_YES" -eq 1 ]; then
        return 0
    fi
    if [ "$default" = y ]; then hint="[Y/n]"; else hint="[y/N]"; fi
    while true; do
        printf '%s %s ' "$question" "$hint" >/dev/tty
        IFS= read -r reply </dev/tty || return 1
        case ${reply:-$default} in
            [Yy] | [Yy][Ee][Ss]) return 0 ;;
            [Nn] | [Nn][Oo]) return 1 ;;
        esac
    done
}

usage() {
    cat <<EOF
Usage: $0 [options]

Install packages and symlink configs from this dotfiles repo.

Options:
  -y, --yes         answer yes to every question
  -n, --dry-run     print what would be done, change nothing
  -l, --links-only  only create the config symlinks
  -h, --help        show this help
EOF
}

# -----------------------------------------------------------------------------
# OS detection
# -----------------------------------------------------------------------------

OS=""      # macos | ubuntu | fedora
PKG_MGR="" # brew | apt | dnf
OS_PRETTY=""

detect_os() {
    case $(uname -s) in
        Darwin)
            OS=macos PKG_MGR=brew
            OS_PRETTY="macOS $(sw_vers -productVersion)"
            ;;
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
# Package resolution
# -----------------------------------------------------------------------------

# Print the package(s) of one list entry for the current OS ("-" if unavailable)
resolve_entry() {
    local name brew apt dnf value
    IFS='|' read -r name brew apt dnf <<<"$1"
    case $PKG_MGR in
        brew) value=$brew ;;
        apt) value=$apt ;;
        dnf) value=$dnf ;;
    esac
    printf '%s\n' "${value:-$name}"
}

entry_name() { printf '%s\n' "${1%%|*}"; }

# Copy a package list into ENTRIES by its array name (bash 3.2 has no namerefs)
load_list() {
    local ref="$1[@]"
    ENTRIES=("${!ref}")
}

# Print "name1 name2 ..." of the entries available on this OS
available_names() {
    local entry names=""
    for entry in "${ENTRIES[@]}"; do
        [ "$(resolve_entry "$entry")" = "-" ] || names="$names $(entry_name "$entry")"
    done
    printf '%s\n' "${names# }"
}

unavailable_names() {
    local entry names=""
    for entry in "${ENTRIES[@]}"; do
        [ "$(resolve_entry "$entry")" = "-" ] && names="$names $(entry_name "$entry")"
    done
    printf '%s\n' "${names# }"
}

# -----------------------------------------------------------------------------
# Package managers
# -----------------------------------------------------------------------------

brew_shellenv() {
    local b
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
        if [ -x "$b" ]; then
            eval "$("$b" shellenv)"
            return 0
        fi
    done
    return 1
}

# Homebrew also installs the Xcode Command Line Tools (git, make, clang)
ensure_homebrew() {
    has brew || brew_shellenv || true
    has brew && return 0
    info "installing Homebrew"
    if [ "$DRY_RUN" -eq 1 ]; then
        run /bin/bash -c '$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)'
        return 0
    fi
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    brew_shellenv || die "Homebrew installed but brew was not found"
}

PKG_INDEX_UPDATED=0
pkg_index_update() {
    [ "$PKG_INDEX_UPDATED" -eq 1 ] && return 0
    PKG_INDEX_UPDATED=1
    case $PKG_MGR in
        brew) run brew update ;;
        apt) run sudo apt-get update ;;
        dnf) run sudo dnf makecache ;;
    esac
}

system_upgrade() {
    case $PKG_MGR in
        brew) run brew upgrade ;;
        apt) run sudo env DEBIAN_FRONTEND=noninteractive apt-get -y upgrade ;;
        dnf) run sudo dnf -y upgrade ;;
    esac
}

install_with_brew() {
    local pkg name formulae=() casks=()
    for pkg in "$@"; do
        name=${pkg#cask:}
        # third-party tap: tap it and trust just this formula/cask (Homebrew >= 7)
        case $name in
            */*/*)
                run brew tap "${name%/*}"
                if brew trust --help >/dev/null 2>&1; then
                    if [ "$name" != "$pkg" ]; then
                        run brew trust --cask "$name"
                    else
                        run brew trust --formula "$name"
                    fi
                fi
                ;;
        esac
        if [ "$name" != "$pkg" ]; then
            casks+=("$name")
        else
            formulae+=("$name")
        fi
    done
    if [ ${#formulae[@]} -gt 0 ]; then
        run brew install "${formulae[@]}" || warn "brew install failed for some of: ${formulae[*]}"
    fi
    if [ ${#casks[@]} -gt 0 ]; then
        run brew install --cask "${casks[@]}" || warn "brew install --cask failed for some of: ${casks[*]}"
    fi
}

# Install all packages in one transaction; if that fails, retry one by one so a
# single broken package doesn't block the rest of the list
install_batch() {
    local pkg failed=()
    run "$@" "${BATCH[@]}" && return 0
    warn "batch install failed, retrying packages one by one"
    for pkg in "${BATCH[@]}"; do
        run "$@" "$pkg" || failed+=("$pkg")
    done
    [ ${#failed[@]} -eq 0 ] || warn "failed to install: ${failed[*]}"
}

# `apt-cache show` also succeeds for names that only other packages refer to
# (e.g. gcc-multilib on arm64), so require an install candidate. No `| grep -q`:
# it would SIGPIPE apt-cache and make the pipeline fail under pipefail.
apt_has_candidate() {
    local policy
    policy=$(LC_ALL=C apt-cache policy "$1" 2>/dev/null) || return 1
    case $policy in
        *"Candidate: (none)"*) return 1 ;;
        *"Candidate: "*) return 0 ;;
        *) return 1 ;;
    esac
}

install_with_apt() {
    local pkg missing=()
    BATCH=()
    for pkg in "$@"; do
        if apt_has_candidate "$pkg"; then
            BATCH+=("$pkg")
        else
            missing+=("$pkg")
        fi
    done
    [ ${#missing[@]} -eq 0 ] || warn "not available in $OS_PRETTY, skipped: ${missing[*]}"
    [ ${#BATCH[@]} -gt 0 ] || return 0
    install_batch sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y
}

install_with_dnf() {
    # dnf5 reports and skips names missing in this Fedora release
    BATCH=("$@")
    install_batch sudo dnf install -y --skip-unavailable
}

# Install one package list (ENTRIES must be loaded)
install_entries() {
    local entry value pkg pkgs=() custom=()
    for entry in "${ENTRIES[@]}"; do
        value=$(resolve_entry "$entry")
        [ "$value" = "-" ] && continue
        for pkg in $value; do
            case $pkg in
                @*) custom+=("${pkg#@}") ;;
                *) pkgs+=("$pkg") ;;
            esac
        done
    done

    if [ ${#pkgs[@]} -gt 0 ]; then
        pkg_index_update
        case $PKG_MGR in
            brew) install_with_brew "${pkgs[@]}" ;;
            apt) install_with_apt "${pkgs[@]}" ;;
            dnf) install_with_dnf "${pkgs[@]}" ;;
        esac
    fi
    for pkg in ${custom[@]+"${custom[@]}"}; do
        "install_$pkg" || warn "installing $pkg failed"
    done
}

# -----------------------------------------------------------------------------
# Custom installers (Linux: upstream releases where distro packages are missing or too old)
# -----------------------------------------------------------------------------

LOCAL_BIN="$HOME/.local/bin"

# GitHub release arch suffix: "x86_64 arm64" style for neovim, "x64 arm64" for tree-sitter
machine_arch() {
    case $(uname -m) in
        x86_64 | amd64) printf 'x86_64\n' ;;
        aarch64 | arm64) printf 'arm64\n' ;;
        *) return 1 ;;
    esac
}

download() { run curl -fsSL --retry 3 -o "$2" "$1"; }

install_neovim() {
    local arch tmp dest
    arch=$(machine_arch) || {
        warn "no Neovim release for $(uname -m)"
        return 1
    }
    info "installing latest Neovim release (nvim-linux-$arch) into ~/.local"
    tmp=$(mktemp -d)
    dest="$HOME/.local/opt"
    download "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$arch.tar.gz" "$tmp/nvim.tar.gz" &&
        run mkdir -p "$dest" "$LOCAL_BIN" &&
        run rm -rf "$dest/nvim-linux-$arch" &&
        run tar -xzf "$tmp/nvim.tar.gz" -C "$dest" &&
        run ln -sfn "$dest/nvim-linux-$arch/bin/nvim" "$LOCAL_BIN/nvim"
    local rc=$?
    rm -rf "$tmp"
    return $rc
}

install_tree_sitter_cli() {
    local arch tmp
    arch=$(machine_arch) || {
        warn "no tree-sitter release for $(uname -m)"
        return 1
    }
    [ "$arch" = x86_64 ] && arch=x64
    info "installing latest tree-sitter CLI release into ~/.local/bin"
    tmp=$(mktemp -d)
    download "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-$arch.gz" "$tmp/ts.gz" &&
        run mkdir -p "$LOCAL_BIN" &&
        run sh -c 'gunzip -c "$1" >"$2" && chmod +x "$2"' sh "$tmp/ts.gz" "$LOCAL_BIN/tree-sitter"
    local rc=$?
    rm -rf "$tmp"
    return $rc
}

install_starship() {
    info "installing starship into ~/.local/bin (official installer)"
    local tmp rc
    tmp=$(mktemp -d)
    download "https://starship.rs/install.sh" "$tmp/install.sh" &&
        run mkdir -p "$LOCAL_BIN" &&
        run sh "$tmp/install.sh" --yes --bin-dir "$LOCAL_BIN"
    rc=$?
    rm -rf "$tmp"
    return $rc
}

# -----------------------------------------------------------------------------
# Repo checkout
# -----------------------------------------------------------------------------

DOTFILES=""

locate_dotfiles() {
    local script_dir=""
    # BASH_SOURCE is /dev/fd/NN (or empty) when the script is piped from curl
    case ${BASH_SOURCE[0]:-} in
        "" | /dev/* | /proc/*) ;;
        *) script_dir=$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd -P) ;;
    esac
    if [ -n "$script_dir" ] && [ -d "$script_dir/.config" ] && [ -e "$script_dir/.git" ]; then
        DOTFILES=$script_dir
        return 0
    fi

    DOTFILES=${DOTFILES_DIR:-$HOME/Github/dotfiles}
    if [ -d "$DOTFILES/.git" ]; then
        info "using existing checkout $DOTFILES"
    else
        has git || die "git is required to clone $REPO_URL"
        info "cloning $REPO_URL into $DOTFILES"
        run mkdir -p "$(dirname "$DOTFILES")"
        run git clone "$REPO_URL" "$DOTFILES"
    fi
    if [ "$DRY_RUN" -eq 0 ] || [ -d "$DOTFILES" ]; then
        DOTFILES=$(cd -P "$DOTFILES" && pwd -P)
    fi
}

# -----------------------------------------------------------------------------
# Symlinks
# -----------------------------------------------------------------------------

LINKED=0 UNCHANGED=0 BACKED_UP=0

is_excluded() {
    local base word
    base=$(basename "$1")
    for word in $LINK_EXCLUDE; do
        [ "$base" = "$word" ] && return 0
    done
    # gitignored paths (e.g. tmux plugins cloned into the config dir)
    git -C "$DOTFILES" check-ignore -q -- "$1" 2>/dev/null
}

# Move whatever is at $1 into the backup dir, keeping its path relative to $HOME
backup() {
    local rel=${1#"$HOME"/}
    run mkdir -p "$(dirname "$BACKUP_DIR/$rel")"
    run mv "$1" "$BACKUP_DIR/$rel"
    BACKED_UP=$((BACKED_UP + 1))
    info "backed up ~/$rel"
}

# link SRC DEST: make DEST a symlink to SRC
link() {
    local src=$1 dest=$2
    # -ef follows symlinks: true for a link to src, or when a parent dir already
    # links into the repo (e.g. ~/.config/tmux -> repo/.config/tmux)
    if [ -e "$dest" ] && [ "$dest" -ef "$src" ]; then
        UNCHANGED=$((UNCHANGED + 1))
        return 0
    fi
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        backup "$dest"
    fi
    run ln -s "$src" "$dest"
    LINKED=$((LINKED + 1))
    info "linked ~/${dest#"$HOME"/} -> ${src#"$DOTFILES"/}"
}

# Directory for an app config: a real dir, so files the app writes there
# (fish_variables, lazy-lock.json, tmux plugins) stay out of the repo
ensure_dir() {
    local dir=$1 src=$2
    if [ -L "$dir" ] && ! [ "$dir" -ef "$src" ]; then
        backup "$dir"
    fi
    [ -d "$dir" ] || run mkdir -p "$dir"
}

link_configs() {
    local src app
    shopt -s dotglob nullglob

    # top-level dotfiles -> ~/
    for src in "$DOTFILES"/*; do
        is_excluded "$src" && continue
        link "$src" "$HOME/$(basename "$src")"
    done

    # .config/<file>       -> ~/.config/<file>
    # .config/<app>/<item> -> ~/.config/<app>/<item>
    [ -d "$HOME/.config" ] || run mkdir -p "$HOME/.config"
    for app in "$DOTFILES"/.config/*; do
        is_excluded "$app" && continue
        if [ -d "$app" ]; then
            ensure_dir "$HOME/.config/$(basename "$app")" "$app"
            for src in "$app"/*; do
                is_excluded "$src" && continue
                link "$src" "$HOME/.config/$(basename "$app")/$(basename "$src")"
            done
        else
            link "$app" "$HOME/.config/$(basename "$app")"
        fi
    done

    shopt -u dotglob nullglob
    info "$LINKED linked, $UNCHANGED already in place, $BACKED_UP backed up"
    [ "$BACKED_UP" -eq 0 ] || info "backups: $BACKUP_DIR"
}

# -----------------------------------------------------------------------------
# Post-install setup
# -----------------------------------------------------------------------------

post_install() {
    # Ubuntu ships bat and fd under different names
    if [ "$OS" = ubuntu ]; then
        if has batcat && ! has bat; then run mkdir -p "$LOCAL_BIN" && run ln -sfn "$(command -v batcat)" "$LOCAL_BIN/bat"; fi
        if has fdfind && ! has fd; then run mkdir -p "$LOCAL_BIN" && run ln -sfn "$(command -v fdfind)" "$LOCAL_BIN/fd"; fi
    fi

    # tmux plugin manager; plugins are installed from tmux with prefix + I
    if has tmux && has git && [ ! -d "$HOME/.config/tmux/plugins/tpm" ]; then
        info "installing tmux plugin manager"
        run git clone --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.config/tmux/plugins/tpm" ||
            warn "cloning tpm failed"
    fi

    # bat only sees custom themes (Catppuccin) after rebuilding its cache
    local bat_cmd=""
    if has bat; then bat_cmd=bat; elif has batcat; then bat_cmd=batcat; fi
    if [ -n "$bat_cmd" ] && [ -d "$HOME/.config/bat/themes" ]; then
        run "$bat_cmd" cache --build || warn "bat cache --build failed"
    fi

    # Midnight Commander catppuccin skin
    local skins="$HOME/.local/share/mc/skins"
    if has mc && has git && [ ! -d "$skins/mc" ]; then
        info "installing Midnight Commander catppuccin skin"
        run mkdir -p "$skins"
        if run git clone --depth 1 https://github.com/catppuccin/mc.git "$skins/mc"; then
            run ln -sfn "$skins/mc/catppuccin.ini" "$skins/catppuccin.ini"
        else
            warn "installing the mc skin failed"
        fi
    fi

    # capture without sudo (wireshark) and serial ports (picocom)
    if [ "$OS" != macos ]; then
        local group
        for group in wireshark dialout; do
            case " $(id -nG "$USER") " in *" $group "*) continue ;; esac
            if getent group "$group" >/dev/null; then
                info "adding $USER to group $group (takes effect after re-login)"
                run sudo usermod -aG "$group" "$USER"
            fi
        done
    fi
}

change_login_shell() {
    local fish_path
    fish_path=$(command -v fish 2>/dev/null) || {
        warn "fish is not installed, login shell not changed"
        return 0
    }
    if [ "${SHELL:-}" = "$fish_path" ]; then
        info "login shell is already $fish_path"
        return 0
    fi
    # chsh only accepts shells listed in /etc/shells (Homebrew's fish is not)
    if ! grep -qx "$fish_path" /etc/shells; then
        run sudo sh -c 'printf "%s\n" "$1" >>/etc/shells' sh "$fish_path"
    fi
    run chsh -s "$fish_path" || warn "chsh failed, run: chsh -s $fish_path"
}

# -----------------------------------------------------------------------------
# Main
# -----------------------------------------------------------------------------

main() {
    while [ $# -gt 0 ]; do
        case $1 in
            -y | --yes) ASSUME_YES=1 ;;
            -n | --dry-run) DRY_RUN=1 ;;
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
    section "Bootstrapping $OS_PRETTY"
    [ "$DRY_RUN" -eq 0 ] || info "dry run: nothing will be changed"

    # Ask everything up front, then run unattended
    local selected=() item var label names missing do_upgrade=0 do_shell=0
    if [ "$LINKS_ONLY" -eq 0 ]; then
        if [ "$ASSUME_YES" -eq 0 ] && ! { : </dev/tty; } 2>/dev/null; then
            die "no terminal to ask questions on, re-run with -y (or -l for links only)"
        fi
        section "Choose what to install"
        for item in "${PACKAGE_LISTS[@]}"; do
            var=${item%%:*} label=${item#*:}
            load_list "$var"
            names=$(available_names)
            [ -n "$names" ] || continue # nothing for this OS (e.g. macOS apps on Linux)
            missing=$(unavailable_names)
            printf '\n%s%s%s: %s\n' "$C_BLUE" "$label" "$C_OFF" "$names"
            [ -z "$missing" ] || printf '  %s(not available on %s: %s)%s\n' "$C_DIM" "$OS" "$missing" "$C_OFF"
            if ask "Install $label?"; then selected+=("$var"); fi
        done
        echo
        if ask "Upgrade already installed packages first?" n; then do_upgrade=1; fi
        if ask "Make fish the login shell?" n; then do_shell=1; fi
    fi

    if [ ${#selected[@]} -gt 0 ] || [ "$do_upgrade" -eq 1 ]; then
        section "Preparing package manager"
        case $PKG_MGR in
            brew) ensure_homebrew ;;
            apt)
                pkg_index_update
                # wireshark: allow non-root capture without the interactive debconf dialog
                run sudo sh -c 'echo "wireshark-common wireshark-common/install-setuid boolean true" | debconf-set-selections'
                ;;
        esac
        [ "$do_upgrade" -eq 0 ] || system_upgrade
    fi

    # needed to clone the repo and to unpack release downloads
    if [ "$PKG_MGR" != brew ] && { ! has git || ! has curl || ! has tar || ! has gzip; }; then
        section "Installing prerequisites (git, curl, tar, gzip)"
        pkg_index_update
        case $PKG_MGR in
            apt) run sudo apt-get install -y git curl ca-certificates tar gzip ;;
            dnf) run sudo dnf install -y git curl tar gzip ;;
        esac
    fi

    for var in ${selected[@]+"${selected[@]}"}; do
        section "Installing ${var#PKGS_}"
        load_list "$var"
        install_entries
    done

    section "Linking configs"
    locate_dotfiles
    info "dotfiles: $DOTFILES"
    run mkdir -p "$HOME/bin" "$LOCAL_BIN"
    link_configs

    if [ "$LINKS_ONLY" -eq 0 ]; then
        section "Post-install setup"
        post_install
        [ "$do_shell" -eq 0 ] || change_login_shell
    fi

    section "Done"
    [ "$LINKS_ONLY" -eq 1 ] || info "start tmux and press prefix + I to install tmux plugins"
}

main "$@"
