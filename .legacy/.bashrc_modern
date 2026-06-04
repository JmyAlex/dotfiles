# Only run for interactive shell
[[ $- != *i* ]] && return

# Better history
export HISTSIZE=50000
export HISTFILESIZE=100000
export HISTCONTROL=ignoreboth:erasedups
export HISTTIMEFORMAT='%F %T '
# Don't record some commands
export HISTIGNORE="&:[ ]*:exit:ls:bg:fg:history:clear"
# Append to the history file, don't overwrite it
shopt -s histappend
# Save multi-line commands as one command
shopt -s cmdhist
shopt -s lithist

# Don't record some commands
export HISTIGNORE="&:[ ]*:exit:ls:bg:fg:history:clear"

# Share history between terminals
PROMPT_COMMAND='history -a; history -n'

# Enable history expansion with space
# E.g. typing !!<space> will replace the !! with your last command
bind Space:magic-space

# Better globbing
shopt -s globstar      # ** recursive glob
shopt -s nullglob      # no literal *.txt if no matches
shopt -s dotglob       # include hidden files in globs
shopt -s extglob       # extended patterns

# Better cd behavior
shopt -s autocd        # type directory name to cd into it
shopt -s cdspell       # fix small typos in cd
shopt -s dirspell      # fix directory spelling during completion
# Update window size after every command
shopt -s checkwinsize

shopt -s no_empty_cmd_completion

# Prevent file overwrite on stdout redirection
# Use `>|` to force redirection to an existing file
set -o noclobber

# Completion
if [[ -f /etc/bash_completion ]]; then
    . /etc/bash_completion
fi

# Fish-like command-not-found hints on Ubuntu
if [[ -f /etc/bash_command_not_found ]]; then
    . /etc/bash_command_not_found
fi

# Useful aliases
alias ls='ls --color=auto --group-directories-first'
alias ll='ls -lah'
alias la='ls -A'
alias grep='grep --color=auto'
alias ip='ip --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# Safer defaults
alias rm='rm -I'
alias cp='cp -i'
alias mv='mv -i'

# Git aliases
alias gs='git status'
alias gd='git diff'
alias gl='git log --oneline --graph --decorate --all'
alias ga='git add'
alias gc='git commit'
alias gp='git push'

# fzf key bindings and completion
eval "$(fzf --bash)"

eval "$(zoxide init bash)"

eval "$(starship init bash)"
