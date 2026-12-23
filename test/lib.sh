# Helpers for test/run.

passed=0 failed=0 skipped=0 homes=0
H=

# The shell under test. macOS ships an old bash, so test that one there even
# when Homebrew has a newer one.
case $OSTYPE in
  darwin*) BASH_BIN=/bin/bash ;;
  *) BASH_BIN=$(command -v bash) ;;
esac

BASE_PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
[ -d /opt/homebrew/bin ] && BASE_PATH=/opt/homebrew/bin:$BASE_PATH

section() { printf '\n%s\n' "$1"; }
pass() { passed=$((passed + 1)); printf '  ok    %s\n' "$1"; }
fail() { failed=$((failed + 1)); printf '  FAIL  %s\n' "$1"; shift; [ $# -eq 0 ] || printf '        %s\n' "$@"; }

check() { # name, actual, expected
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "wanted: [$3]" "got:    [$2]"; fi
}
contains() { # name, text, part
  case $2 in *"$3"*) pass "$1" ;; *) fail "$1" "wanted something with: [$3]" "got: [$2]" ;; esac
}
lacks() { # name, text, part
  case $2 in *"$3"*) fail "$1" "wanted nothing with: [$3]" "got: [$2]" ;; *) pass "$1" ;; esac
}
succeeds() { # name, command...
  local name=$1 out; shift
  if out=$("$@" 2>&1); then pass "$name"; else fail "$name" "failed: $*" "$out"; fi
}

# True if the program can be tested. Otherwise records a skip, or a failure
# when the program is listed in DOTFILES_TEST_REQUIRE.
have() { # program, what is being tested
  PATH=$BASE_PATH command -v "$1" >/dev/null 2>&1 && return 0
  skip "$1" "$2"
  return 1
}
skip() { # program, what is being tested
  case " ${DOTFILES_TEST_REQUIRE:-} " in
    *" $1 "*) fail "$2" "$1 is required here but isn't available" ;;
    *) skipped=$((skipped + 1)); printf '  skip  %s (no %s)\n' "$2" "$1" ;;
  esac
}

# Stops the whole run unless $H is a home folder that the tests made.
guard_home() {
  case $H in
    "$T"/home-*) [ -f "$T/.throwaway" ] && [ -d "$H" ] && [ "$H" != "$REAL_HOME" ] && return 0 ;;
  esac
  echo "STOPPED: [$H] isn't a throwaway home folder" >&2
  # $$ is the main script even when this runs in a subshell.
  kill -TERM $$
  exit 1
}

new_home() {
  homes=$((homes + 1))
  H="$T/home-$homes"
  mkdir "$H" || exit 1
  guard_home
  : > "$H/.hushlogin" # Ubuntu prints notices in new home folders without this.
}

# Runs a command with nothing from the real environment. Extra VAR=value
# arguments can come before the command.
in_home() {
  guard_home
  (cd "$H" && exec env -i HOME="$H" USER=tester LOGNAME=tester TERM=xterm-256color \
    LANG="$TEST_LANG" PATH="$BASE_PATH" TMUX_TMPDIR="$T" \
    BASH_SILENCE_DEPRECATION_WARNING=1 "$@")
}
case $OSTYPE in darwin*) TEST_LANG=en_US.UTF-8 ;; *) TEST_LANG=C.UTF-8 ;; esac

install_here() { in_home "$BASH_BIN" "${1:-$REPO}/install" 2>&1; }

# Runs code in an interactive shell and prints everything it outputs. bash
# complains when it has no terminal, so those lines are left out.
sh_run() { # shell, code, VAR=value...
  local bin=$1 code=$2; shift 2
  [ "$bin" != bash ] || bin=$BASH_BIN
  in_home "$@" "$bin" -ic "$code" 2>&1 | grep -vE 'cannot set terminal process group|no job control in this shell'
}

# Prints the prompt a shell shows in a folder, without colours unless asked.
prompt_in() { # shell, folder, VAR=value...
  local bin=$1 dir=$2; shift 2
  [ "$bin" != bash ] || bin=$BASH_BIN
  printf 'cd "%s"\necho; echo MARK\nexit\n' "$dir" | in_home "$@" "$bin" -i 2>&1 |
    awk '/^MARK/ { exit } { print }' | tail -n 3
}
plain() { sed "s/$(printf '\033')\[[0-9;?]*[a-zA-Z]//g"; }

# A folder with links to the system's programs except the optional ones.
make_bare_path() {
  BARE="$T/bare"
  [ ! -d "$BARE" ] || return 0
  mkdir "$BARE"
  local dir
  for dir in /bin /usr/bin /usr/local/bin; do
    find "$dir" -maxdepth 1 ! -type d -exec ln -sf {} "$BARE" \;
  done
  (cd "$BARE" && rm -f sudo apt-get fzf zoxide tmux vim vi node npm pyenv brew xdg-open pbcopy clip.exe)
}

stub() { # name, body; puts a fake program in the home folder's stubs folder
  mkdir -p "$H/stubs"
  printf '#!/bin/sh\n%s\n' "$2" > "$H/stubs/$1"
  chmod +x "$H/stubs/$1"
}

# Terminals. Each one is a tmux session that ignores the tmux config under test.
term() { in_home tmux -L term -f /dev/null "$@"; }
term_open() { # name, command
  term new-session -d -s "$1" -x 120 -y 40 "$2"
}
term_screen() { term capture-pane -p -t "$1" 2>/dev/null; }
term_wait() { # name, text; waits until the text is on screen
  local n=0
  while [ $n -lt 100 ]; do
    case $(term_screen "$1") in *"$2"*) return 0 ;; esac
    sleep 0.1
    n=$((n + 1))
  done
  return 1
}
term_type() { term send-keys -t "$1" -l -- "$2"; }
term_key() { local name=$1; shift; term send-keys -t "$name" "$@"; }
sees() { # test name, terminal name, text
  if term_wait "$2" "$3"; then pass "$1"; else fail "$1" "wanted on screen: [$3]" "$(term_screen "$2")"; fi
}
# Runs a command in a terminal and waits until it ends.
term_run() { # command
  local n=0
  term_open run "$1"
  while term has-session -t run 2>/dev/null; do
    sleep 0.05
    n=$((n + 1))
    [ $n -lt 300 ] || { term kill-session -t run; return 1; }
  done
}

# Copies everything except hidden files, which the config doesn't use, and the
# private git config that the old layout kept in the repo.
copy_repo() { # destination
  mkdir -p "$1" && (cd "$SOURCE" && tar -cf - --exclude=./git/gitconfig.symlink ./[!.]*) |
    (cd "$1" && tar -xf -)
}

# Every file and link under a folder, with contents.
snapshot() {
  (cd "$1" && find . \( -type f -o -type l \) | LC_ALL=C sort | while IFS= read -r f; do
    if [ -L "$f" ]; then printf '%s -> %s\n' "$f" "$(readlink "$f")"
    else printf '%s %s\n' "$f" "$(cksum < "$f")"; fi
  done)
}

backups() { # file name; prints how many backups of it exist
  find "$H" -maxdepth 1 -name "$1.backup.*" | wc -l | tr -d ' '
}

real_home_state() {
  local f
  for f in .zshrc .bashrc .bash_profile .profile .gitconfig .gitignore .vimrc .vim .tmux.conf \
    .atom .irbrc .gemrc .shellrc.local .config/claude-accounts.map .local/bin/claude-router \
    .local/bin/claude-account-status .claude-work/.shared-links; do
    if [ -L "$REAL_HOME/$f" ]; then echo "$f -> $(readlink "$REAL_HOME/$f")"
    elif [ -f "$REAL_HOME/$f" ]; then echo "$f $(cksum < "$REAL_HOME/$f")"
    elif [ -d "$REAL_HOME/$f" ]; then echo "$f folder"; fi
  done
  find "$REAL_HOME" -maxdepth 1 -name '*.backup.*' 2>/dev/null | wc -l
}

cleanup() {
  PATH=$BASE_PATH TMUX_TMPDIR=$T tmux -L term kill-server 2>/dev/null
  [ -f "$T/.throwaway" ] || return
  # Programs that are still closing can write a last file.
  rm -rf "$T" 2>/dev/null || { sleep 1; rm -rf "$T"; }
}
