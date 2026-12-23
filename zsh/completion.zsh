[[ -z ${HOMEBREW_PREFIX:-} ]] || fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)
typeset -U fpath

# compinit reuses its saved list until the number of completions changes. -i
# skips folders that other users can write to, without asking.
mkdir -p ~/.cache/zsh
autoload -Uz compinit
compinit -i -d ~/.cache/zsh/zcompdump-$ZSH_VERSION

# Lower case also matches upper case.
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
# Choose from the list of completions with the arrow keys.
zstyle ':completion:*' menu select
# Pasting a tab doesn't start completion.
zstyle ':completion:*' insert-tab pending

_c() { _files -W "$PROJECTS" -/ }
compdef _c c
