# An alias with the same name would break the definitions below.
unalias c extract lastlog pubkey tunnel 2>/dev/null

# Go to a project: c <name>. Tab completes the names.
c() {
  cd "$PROJECTS/${1:-}" || return
}

# Unpack an archive, or mount a .dmg on a Mac: extract <file>
# Based on http://nparikh.org/notes/zshrc.txt
extract() {
  if [ ! -f "${1:-}" ]; then
    echo "extract: '${1:-}' is not a file" >&2
    return 1
  fi
  case $1 in
    *.tar.bz2 | *.tbz2) tar -jxvf "$1" ;;
    *.tar.gz | *.tgz) tar -zxvf "$1" ;;
    *.tar) tar -xvf "$1" ;;
    *.bz2) bunzip2 "$1" ;;
    *.gz) gunzip "$1" ;;
    *.zip | *.ZIP) unzip "$1" ;;
    *.pax) pax -r < "$1" ;;
    *.pax.Z) uncompress -c "$1" | pax -r ;;
    *.Z) uncompress "$1" ;;
    *.dmg) hdiutil mount "$1" ;;
    *)
      echo "extract: don't know how to unpack '$1'" >&2
      return 1
      ;;
  esac
}

# Open the newest .log file in this folder.
lastlog() {
  local file
  file=$(find . -maxdepth 1 -name '*.log' -exec ls -td {} + 2>/dev/null | head -n 1)
  if [ -z "$file" ]; then
    echo "lastlog: no .log files here" >&2
    return 1
  fi
  less "$file"
}

# Copy my public key, or print it where there's no clipboard.
pubkey() {
  local name file=""
  for name in id_ed25519 id_ecdsa id_rsa; do
    if [ -f "$HOME/.ssh/$name.pub" ]; then
      file="$HOME/.ssh/$name.pub"
      break
    fi
  done
  if [ -z "$file" ]; then
    echo "No public key in ~/.ssh. Make one with: ssh-keygen -t ed25519" >&2
    return 1
  fi
  for name in pbcopy clip.exe; do
    if command -v "$name" >/dev/null 2>&1 && "$name" < "$file" 2>/dev/null; then
      echo "Public key ${file##*/} copied to the clipboard."
      return 0
    fi
  done
  cat "$file"
}

# Reach a port on another machine at the same port here: tunnel <port> <host>
tunnel() {
  ssh -N -f -L "localhost:${1}:localhost:${1}" "$2"
}
