# Node through nvm, and Python through pyenv. Loading either one in full is
# slow, so this only puts their programs on PATH and loads the rest on first use.

# Prints the folder of nvm's default Node version, read from nvm's own files.
# The default can be a version, part of one, or the name of another alias.
_nvm_default_bin() {
  local name="" next=default tries=0 version
  while [ -f "$NVM_DIR/alias/$next" ] && [ "$tries" -lt 10 ]; do
    name=""
    read -r name < "$NVM_DIR/alias/$next"
    next=$name
    tries=$((tries + 1))
  done
  case $name in
    node | stable) name="" ;;
    v[0-9]* | [0-9]*) name=${name#v} ;;
    *) return 1 ;;
  esac
  if [ -n "$name" ] && [ -d "$NVM_DIR/versions/node/v$name/bin" ]; then
    printf '%s\n' "$NVM_DIR/versions/node/v$name/bin"
    return 0
  fi
  # Pick the newest installed version that matches.
  version=$(command ls "$NVM_DIR/versions/node" 2>/dev/null | sed -n 's/^v//p' |
    awk -v want="${name:+$name.}" 'want == "" || index($0, want) == 1' |
    sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1)
  [ -n "$version" ] && printf '%s\n' "$NVM_DIR/versions/node/v$version/bin"
}

if [ -s "${NVM_DIR:=$HOME/.nvm}/nvm.sh" ]; then
  export NVM_DIR
  # nvm sets NVM_BIN when a version is chosen. Keep a choice made in a parent shell.
  if [ -x "${NVM_BIN:-}/node" ]; then
    path_prepend "$NVM_BIN"
  elif _nvm_bin=$(_nvm_default_bin); then
    path_prepend "$_nvm_bin"
  fi
  unset _nvm_bin

  nvm() {
    unset -f nvm
    . "$NVM_DIR/nvm.sh" --no-use
    nvm "$@"
  }
else
  unset NVM_DIR
fi

if [ -x "${PYENV_ROOT:=$HOME/.pyenv}/bin/pyenv" ] || command -v pyenv >/dev/null 2>&1; then
  export PYENV_ROOT
  [ ! -d "$PYENV_ROOT/bin" ] || path_prepend "$PYENV_ROOT/bin"
  path_prepend "$PYENV_ROOT/shims"

  pyenv() {
    unset -f pyenv
    if [ -n "${ZSH_VERSION:-}" ]; then
      eval "$(command pyenv init - --no-rehash zsh)"
    else
      eval "$(command pyenv init - --no-rehash bash)"
    fi
    pyenv "$@"
  }
else
  unset PYENV_ROOT
fi
