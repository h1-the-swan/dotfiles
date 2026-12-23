[[ -z ${HOMEBREW_PREFIX:-} ]] || fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)
typeset -U fpath

# Reuse the saved list of completions until a folder that provides them changes.
() {
  local dump=~/.cache/zsh/zcompdump-$ZSH_VERSION dir
  autoload -Uz compinit
  if [[ -s $dump ]]; then
    for dir in $fpath; do
      [[ $dir -nt $dump ]] && { rm -f $dump; break }
    done
  fi
  if [[ -s $dump ]]; then
    compinit -C -d $dump
  else
    mkdir -p ${dump:h}
    # -i skips folders that other users can write to, without asking.
    compinit -i -d $dump
  fi
}

# Lower case also matches upper case.
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
# Pasting a tab doesn't start completion.
zstyle ':completion:*' insert-tab pending

_c() { _files -W "$PROJECTS" -/ }
compdef _c c
