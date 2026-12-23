. "$SOURCE/test/shell-checks.sh"

if have zsh "everything shared with bash"; then
  test_shell zsh

  # On a Mac the config sets HOMEBREW_PREFIX itself, so this only tests Linux.
  dir="$H/brew/share/zsh/site-functions"
  mkdir -p "$dir"
  echo '#compdef unsafe' > "$dir/_unsafe"
  chmod 777 "$dir"
  for start in first second; do
    lacks "the $start shell skips completions that others can write to" \
      "$(sh_run zsh 'print -l $fpath; print ${_comps[unsafe]}' HOMEBREW_PREFIX="$H/brew")" unsafe
    lacks "the $start shell drops their folder" "$(sh_run zsh 'print -l $fpath' HOMEBREW_PREFIX="$H/brew")" "$dir"
  done
fi
