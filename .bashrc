# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Aliases
alias cls='clear'
if command -v eza >/dev/null 2>&1; then
    alias ll='eza -l'
    alias la='eza -la'
    alias ls='eza'
fi
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# Added by cua-driver-rs installer — see https://github.com/trycua/cua
export PATH="$HOME/.local/bin:$PATH"

export EDITOR=micro
export VISUAL=micro
