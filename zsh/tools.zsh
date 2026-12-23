# Optional tools. Each one is used only where it's installed.

# fzf searches history with Ctrl-R. From 0.48 it prints its own setup. Older
# versions come with a file, and its place depends on how fzf was installed.
# Older setups print an error when zsh runs without a terminal, as it does when
# an editor starts it to read the environment.
if [[ -n $TTY ]] && (( $+commands[fzf] )); then
  () {
    local setup file
    if setup=$(fzf --zsh 2>/dev/null); then
      eval "$setup"
      return
    fi
    for file in /usr/share/doc/fzf/examples /usr/share/fzf \
      ${HOMEBREW_PREFIX:-/usr/local}/opt/fzf/shell ~/.fzf/shell; do
      if [[ -r $file/key-bindings.zsh ]]; then
        . $file/key-bindings.zsh
        return
      fi
    done
  }
fi

# z <part of a name> jumps to a folder I visit often.
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi

# Grey suggestions from history. The right arrow accepts one.
# install-tools looks in the same folders, in its installed function.
() {
  local dir
  for dir in ${HOMEBREW_PREFIX:-/usr/local}/share /usr/share /usr/share/zsh/plugins; do
    if [[ -r $dir/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
      . $dir/zsh-autosuggestions/zsh-autosuggestions.zsh
      return
    fi
  done
}
