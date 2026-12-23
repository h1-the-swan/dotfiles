# Settings for macOS only.

# Homebrew is in /opt/homebrew on Apple Silicon and /usr/local on Intel.
for dir in /opt/homebrew /usr/local; do
  if [ -x "$dir/bin/brew" ]; then
    export HOMEBREW_PREFIX=$dir
    path_prepend "$dir/sbin"
    path_prepend "$dir/bin"
    break
  fi
done
unset dir

alias ls='ls -GFh'
export CLICOLOR=1
# Easier to read on a black background than the default colours.
export LSCOLORS=gxBxhxDxfxhxhxhxhxcxcx
