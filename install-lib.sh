# Helpers for install and install-claude-router, which set root to the folder of
# this repo before loading this. Works in bash 3.2.

# Prints a path with links in its folders resolved. The end of the path doesn't
# have to exist.
real_path() {
  local dir=$1 rest=""
  while [ ! -d "$dir" ]; do
    rest="/$(basename "$dir")$rest"
    dir=$(dirname "$dir")
  done
  dir=$(cd -P "$dir" && pwd)
  printf '%s\n' "${dir%/}$rest"
}

# Prints the path a link leads to, whether or not anything is there.
link_target() {
  local target
  target=$(readlink "$1")
  case $target in
    /*) ;;
    *) target=$(dirname "$1")/$target ;;
  esac
  real_path "$target"
}

# Prints where a chain of links ends, whether or not anything is there.
follow_links() {
  local path=$1 hops=0
  while [ -L "$path" ]; do
    hops=$((hops + 1))
    [ "$hops" -le 40 ] || { echo "$1 is a link that leads back to itself" >&2; return 1; }
    path=$(link_target "$path")
  done
  printf '%s\n' "$path"
}

timestamp=$(date +%Y%m%d-%H%M%S)

say() { printf '%16s  %s\n' "$1" "$2"; }
short() { printf '%s\n' "~${1#"$HOME"}"; }

backup_name() {
  local name="$1.backup.$timestamp" n=1
  while [ -e "$name" ] || [ -L "$name" ]; do
    name="$1.backup.$timestamp-$n"
    n=$((n + 1))
  done
  printf '%s\n' "$name"
}

back_up() {
  local backup
  backup=$(backup_name "$1")
  mv "$1" "$backup"
  say "backed up" "$(short "$1") to $(short "$backup")"
}

# Copies a file's contents to a backup and leaves the file in place.
copy_to_backup() { # file to copy, path to name the backup after
  local backup
  backup=$(backup_name "$2")
  cp -p "$1" "$backup"
  say "backed up" "$(short "$2") to $(short "$backup")"
}

link() { # path in the repo, path in the home folder
  local src="$root/$1" dst="$HOME/$2"
  step="linking ~/$2"
  if [ -L "$dst" ] && [ "$(link_target "$dst")" = "$src" ]; then
    say "already right" "~/$2"
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    back_up "$dst"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  say "linked" "~/$2"
}
