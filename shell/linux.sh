# Settings for Linux only, including WSL.

alias ls='ls -Fh --color=auto'

if command -v xdg-open >/dev/null 2>&1; then
  alias open=xdg-open
fi
