# Disable fish greeting message
set -g fish_greeting ""

# Set environment variables
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx PAGER less

set -gx LESS "-R -M -i"
set -gx LESSHISTFILE -

# Set $PATH
fish_add_path ~/bin
fish_add_path ~/.local/bin
fish_add_path ~/.cargo/bin
fish_add_path /Applications/ArmGNUToolchain/13.3.rel1/arm-none-eabi/bin/

# fzf theme
set -Ux FZF_DEFAULT_OPTS "\
--color=bg+:#414559,bg:#303446,spinner:#f2d5cf,hl:#e78284 \
--color=fg:#c6d0f5,header:#e78284,info:#ca9ee6,pointer:#f2d5cf \
--color=marker:#f2d5cf,fg+:#c6d0f5,prompt:#ca9ee6,hl+:#e78284"

set -gx MANPAGER "sh -c 'col -bx | bat -l man --paging=always -p'"
set -gx LS_COLORS (vivid generate catppuccin-frappe)

# Disable Atuin's automatic keybindings
set -gx ATUIN_NOBIND true

set -gx LG_CONFIG_FILE "$HOME/.config/lazygit/config.yml"

#navigation
function ... ; cd ../.. ; end
function .... ; cd ../../.. ; end
function ..... ; cd ../../../.. ; end

#eza
alias ls="eza --group-directories-first --icons"
alias ll="eza --group-directories-first --icons --all --long --header"
alias lth="eza --icons --long --sort modified"
alias lg="eza --group-directories-first --icons --long --all --git"
alias lb='eza -lah --sort=size'
alias lt='eza --tree --level=2 --icons'
alias lta='eza --tree --level=3 --all --icons'

alias vim="nvim"
alias delta="delta --syntax-theme Catppuccin-frappe"
alias delta2="delta --features side-by-side"

if status --is-interactive
    abbr --add gl git log
    abbr --add gd "git diff | delta"
    abbr --add gc git commit
    abbr --add gb git branch
    abbr --add gca git commit --amend
    abbr --add gco git checkout
    abbr --add gs git status --short --branch --untracked-files=no
    abbr --add gsu git status --short --branch
end

function tm_session --description "Create tmux session with name of PWD"
    set --local session_name $(basename $PWD)
    tmux new-session -d -s $session_name
end

function generate_tags --description "Generate ctags and cscope for C"
    find -name '*.[hc]' -exec ctags '{}' + ; find -name '*.[hc]' -exec cscope -b '{}' +
end

function croot
    cd (git rev-parse --show-toplevel)
end

function sshx
    env TERM=xterm-256color ssh $argv
end

# ALT-C - cd into the selected directory
bind "ç" fzf-cd-widget

# Catppuccin color palette
# --> special
set -l foreground c6d0f5
set -l selection 414559
# --> palette
set -l teal 81c8be
set -l flamingo eebebe
set -l mauve ca9ee6
set -l pink f4b8e4
set -l red e78284
set -l peach ef9f76
set -l green a6d189
set -l yellow e5c890
set -l blue 8caaee
set -l gray 737994
# Syntax Highlighting
set -g fish_color_normal $foreground
set -g fish_color_command $blue
set -g fish_color_param $flamingo
set -g fish_color_keyword $red
set -g fish_color_quote $green
set -g fish_color_redirection $pink
set -g fish_color_end $peach
set -g fish_color_error $red
set -g fish_color_gray $gray
set -g fish_color_selection --background=$selection
set -g fish_color_search_match --background=$selection
set -g fish_color_operator $pink
set -g fish_color_escape $flamingo
set -g fish_color_autosuggestion $gray
set -g fish_color_cancel $red
# Prompt
set -g fish_color_cwd $yellow
set -g fish_color_user $teal
set -g fish_color_host $blue
# Completion Pager
set -g fish_pager_color_progress $gray
set -g fish_pager_color_prefix $pink
set -g fish_pager_color_completion $foreground
set -g fish_pager_color_description $gray

# tool setup
starship init fish | source
zoxide init fish | source
fzf --fish | source
atuin init fish | source

function fish_user_key_bindings
    # First, load fzf's internal bindings if they exist
    if type -q fzf_key_bindings
        fzf_key_bindings
    end

    # Erase fzf's history binding explicitly
    bind --erase \cr
    if bind -M insert >/dev/null 2>&1
        bind -M insert --erase \cr
    end

    # Explicitly bind Ctrl+R to Atuin for Emacs/Standard and Vi Insert modes
    bind \cr _atuin_search
    bind -M insert \cr _atuin_search
end

# Added by LM Studio CLI (lms)
set -gx PATH $PATH /Users/jeremy/.lmstudio/bin
# End of LM Studio CLI section

for _f in $HOME/.config/herdr/plugins/github/herdr-automatic-rename-*/shell/hook.fish
    test -r "$_f"; and source "$_f"; and break
end
