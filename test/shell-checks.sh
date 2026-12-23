# Checks for settings that work the same in bash and zsh.

make_bare_path

make_git_repo() { # folder
  in_home git init -q "$1"
  in_home git -C "$1" config user.name Ada
  in_home git -C "$1" config user.email ada@example.com
  in_home git -C "$1" commit -q --allow-empty -m first
}

test_shell() { # shell
  local sh=$1 rc=".$1rc" out dir

  section "$sh"
  new_home
  install_here >/dev/null
  check "starts without output" "$(sh_run "$sh" true)" ""
  check "starts without output when optional tools are missing" "$(sh_run "$sh" true PATH="$BARE")" ""
  check "loads settings from the checkout" "$(sh_run "$sh" 'printf %s "$DOTFILES"')" "$REPO"

  # Aliases and functions
  contains "has short git aliases" "$(sh_run "$sh" 'alias gco; alias gd; alias glog; alias gl')" "git pull --prune"
  mkdir -p "$H/code/project" "$H/list"
  check "c goes to a project" "$(sh_run "$sh" 'c project && pwd')" "$H/code/project"
  touch "$H/list/file"; mkdir "$H/list/dir"
  contains "ls marks folders" "$(sh_run "$sh" 'ls list')" "dir/"
  contains "l lists sizes" "$(sh_run "$sh" 'l list')" "total"
  echo text > "$H/list/a b.txt"
  (cd "$H/list" && tar -czf "a b.tar.gz" "a b.txt" && rm "a b.txt")
  check "extract unpacks an archive" "$(sh_run "$sh" 'cd list; extract "a b.tar.gz" >/dev/null 2>&1; cat "a b.txt"')" text
  contains "extract rejects a missing file" "$(sh_run "$sh" 'extract nope.zip')" "not a file"
  echo old > "$H/list/old.log"; touch -t 202001010000 "$H/list/old.log"; echo new > "$H/list/new one.log"
  check "lastlog opens the newest log" "$(sh_run "$sh" 'cd list; lastlog | cat')" new
  stub ssh 'echo "$@"'
  check "tunnel forwards a port" "$(sh_run "$sh" 'PATH=~/stubs:$PATH; tunnel 8888 host.example.com')" \
    "-N -f -L localhost:8888:localhost:8888 host.example.com"

  # pubkey
  contains "pubkey says when there's no key" "$(sh_run "$sh" pubkey PATH="$BARE")" "No public key"
  mkdir "$H/.ssh"; echo "ssh-ed25519 AAAA ada@example.com" > "$H/.ssh/id_ed25519.pub"
  check "pubkey prints the key when there's no clipboard" "$(sh_run "$sh" pubkey PATH="$BARE")" "ssh-ed25519 AAAA ada@example.com"
  for clip in clip.exe pbcopy; do
    stub "$clip" "cat > '$H/clipboard'"
    out=$(sh_run "$sh" pubkey PATH="$H/stubs:$BARE")
    contains "pubkey copies the key with $clip" "$out $(cat "$H/clipboard")" "copied to the clipboard. ssh-ed25519 AAAA ada@example.com"
    rm -f "$H/stubs/$clip" "$H/clipboard"
  done

  # Environment
  out=$(sh_run "$sh" 'echo "$PATH"')
  case $out in "$H/.local/bin:"*) pass "puts ~/.local/bin first on PATH" ;; *) fail "puts ~/.local/bin first on PATH" "$out" ;; esac
  out=$(sh_run "$sh" 'echo "$PATH"' PATH="$BASE_PATH:$H/.local/bin")
  case $out in "$H/.local/bin:"*) pass "moves ~/.local/bin ahead of the system folders" ;; *) fail "moves ~/.local/bin ahead of the system folders" "$out" ;; esac
  out=$(sh_run "$sh" 'echo "$PATH"' PATH="$H/venv/bin:$H/.local/bin:$BASE_PATH")
  case $out in *"$H/venv/bin:$H/.local/bin:"*) pass "keeps an active virtualenv ahead" ;; *) fail "keeps an active virtualenv ahead" "$out" ;; esac
  lacks "keeps ./bin off PATH" ":$(sh_run "$sh" 'echo "$PATH"'):" ":./bin:"
  check "leaves TERM alone" "$(sh_run "$sh" 'echo "$TERM"' TERM=tmux-256color)" tmux-256color
  have vim "$sh uses Vim as the editor" && check "uses Vim as the editor" "$(sh_run "$sh" 'echo "$EDITOR"')" vim

  # Reloading and local settings
  check "reload! picks up changes" "$(sh_run "$sh" 'echo "alias fresh=\"echo hi\"" > ~/.shellrc.local; reload!; alias fresh' | sed 's/^alias //')" "fresh='echo hi'"
  check "reload! doesn't repeat PATH entries" "$(sh_run "$sh" 'a=$PATH; reload!; [ "$a" = "$PATH" ] && echo same')" same
  echo 'alias gs="echo mine"; export PROJECTS=/tmp EDITOR=nano' > "$H/.shellrc.local"
  check "local settings override shared ones" "$(sh_run "$sh" 'alias gs; echo "$PROJECTS $EDITOR"' | sed 's/^alias //')" "$(printf "gs='echo mine'\n/tmp nano")"
  rm "$H/.shellrc.local"

  # Existing aliases that share a name with a function, as a guest machine may have
  if [ "$sh" = bash ]; then
    printf '%s\n' "alias c=clear" | cat - "$H/.bashrc" > "$H/x" && mv "$H/x" "$H/.bashrc"
    check "replaces an alias that clashes with a function" "$(sh_run "$sh" 'c project && pwd')" "$H/code/project"
  fi

  # The Claude router
  stub claude 'echo "unrouted: $*"'
  start='PATH=~/stubs:$PATH; claude "a b" c'
  check "leaves claude alone where the router isn't set up" "$(sh_run "$sh" "$start")" "unrouted: a b c"
  mkdir -p "$H/.config" "$H/.local/bin"
  touch "$H/.config/claude-accounts.map"
  out=$(sh_run "$sh" "$start; echo \"code \$?\"")
  contains "claude stops when there's a map but no router" "$out" "claude-router is missing"
  contains "claude fails when there's a map but no router" "$out" "code 1"
  lacks "claude never starts without the router" "$out" unrouted
  rm "$H/.config/claude-accounts.map"
  ln -s "$H/gone" "$H/.local/bin/claude-router"
  contains "claude stops when the router's link is dead" "$(sh_run "$sh" "$start")" "claude-router is missing"
  rm "$H/.local/bin/claude-router"
  mkdir "$H/.claude-work"; touch "$H/.claude-work/.shared-links"
  contains "claude stops when the router and the map are both gone" "$(sh_run "$sh" "$start")" "claude-router is missing"
  rm -r "$H/.claude-work"
  printf '#!/bin/sh\necho "routed: $*"\n' > "$H/.local/bin/claude-router"; chmod +x "$H/.local/bin/claude-router"
  check "claude goes through the router" "$(sh_run "$sh" "$start")" "routed: claude a b c"
  check "command claude skips the router" "$(sh_run "$sh" 'PATH=~/stubs:$PATH; command claude x')" "unrouted: x"
  rm "$H/.local/bin/claude-router"

  # nvm
  dir="$H/.nvm"
  mkdir -p "$dir/alias/lts" "$dir/versions/node/v9.9.9/bin" "$dir/versions/node/v24.2.0/bin" "$dir/versions/node/v24.18.0/bin"
  for v in v9.9.9 v24.2.0 v24.18.0; do
    printf '#!/bin/sh\necho %s\n' "$v" > "$dir/versions/node/$v/bin/node"; chmod +x "$dir/versions/node/$v/bin/node"
  done
  echo 'echo "nvm loaded"; nvm() { echo "nvm ran: $*"; }' > "$dir/nvm.sh"
  echo lts/krypton > "$dir/alias/lts/*"; echo v24.2.0 > "$dir/alias/lts/krypton"
  for pair in 'lts/*=v24.2.0' 'lts/krypton=v24.2.0' 'node=v24.18.0' '24=v24.18.0' '24.2=v24.2.0' 'v9.9.9=v9.9.9' '9.9.9=v9.9.9'; do
    echo "${pair%=*}" > "$dir/alias/default"
    check "finds node for the default ${pair%=*}, without loading nvm" "$(sh_run "$sh" 'node')" "${pair#*=}"
  done
  echo 77 > "$dir/alias/default"
  check "starts quietly when the default isn't installed" "$(sh_run "$sh" true)" ""
  echo node > "$dir/alias/default"
  check "loads nvm when it's used" "$(sh_run "$sh" 'nvm use 9; nvm ls')" "$(printf 'nvm loaded\nnvm ran: use 9\nnvm ran: ls')"
  check "keeps the version chosen in a parent shell" \
    "$(sh_run "$sh" node NVM_BIN="$dir/versions/node/v9.9.9/bin" PATH="$dir/versions/node/v9.9.9/bin:$BASE_PATH")" v9.9.9

  # pyenv
  mkdir -p "$H/.pyenv/bin" "$H/.pyenv/shims"
  printf '#!/bin/sh\n[ "$1" = init ] && echo "pyenv() { echo \\"pyenv ran: \\$*\\"; }"\n' > "$H/.pyenv/bin/pyenv"
  printf '#!/bin/sh\necho shim\n' > "$H/.pyenv/shims/python-test"
  chmod +x "$H/.pyenv/bin/pyenv" "$H/.pyenv/shims/python-test"
  check "finds pyenv's programs" "$(sh_run "$sh" 'python-test; pyenv shell 3; pyenv version')" "$(printf 'shim\npyenv ran: shell 3\npyenv ran: version')"

  # Prompt
  new_home
  install_here >/dev/null
  mkdir "$H/plain"
  make_git_repo "$H/work"
  in_home git -C "$H/work" checkout -q -b 'feat/$(touch${IFS}hacked)%m'
  contains "prompt shows the folder" "$(prompt_in "$sh" plain | plain)" "in plain"
  lacks "prompt shows no branch outside a repo" "$(prompt_in "$sh" plain | plain)" " on "
  contains "prompt shows the branch exactly" "$(prompt_in "$sh" work | plain)" 'in work on feat/$(touch${IFS}hacked)%m'
  check "a branch name can't run commands" "$(find "$H" -name hacked)" ""
  green=$(printf '\033[32m') red=$(printf '\033[31m')
  contains "branch is green when clean" "$(prompt_in "$sh" work | sed "s/$(printf '\033')\[1;3\([0-9]\)m/$(printf '\033')[3\1m/g")" "${green}feat"
  touch "$H/work/new"
  contains "branch is red when changed" "$(prompt_in "$sh" work | sed "s/$(printf '\033')\[1;3\([0-9]\)m/$(printf '\033')[3\1m/g")" "${red}feat"
  in_home git clone -q work clone 2>/dev/null
  lacks "prompt is quiet when everything is pushed" "$(prompt_in "$sh" clone | plain)" unpushed
  in_home git -C clone -c user.name=Ada -c user.email=ada@example.com commit -q --allow-empty -m more
  contains "prompt says when commits are unpushed" "$(prompt_in "$sh" clone | plain)" "with unpushed"
  in_home git -C clone checkout -q --detach
  contains "prompt shows the commit when there's no branch" "$(prompt_in "$sh" clone | plain)" "on $(in_home git -C clone rev-parse --short HEAD)"
  # Repos made by someone else can name commands for git to run.
  in_home git init -q unpacked
  in_home git -C unpacked config core.fsmonitor "touch '$H/ran-unpacked'; false"
  prompt_in "$sh" unpacked >/dev/null
  check "a downloaded repo's config can't run commands" "$(find "$H" -name ran-unpacked)" ""
  in_home git init -q --bare cloned/inner
  in_home git --git-dir=cloned/inner config core.bare false
  in_home git --git-dir=cloned/inner config core.worktree "$H/cloned/inner"
  in_home git --git-dir=cloned/inner config core.fsmonitor "touch '$H/ran-cloned'; false"
  prompt_in "$sh" cloned/inner >/dev/null
  check "a repo hidden inside a clone can't run commands" "$(find "$H" -name ran-cloned)" ""
  in_home git init -q empty
  in_home git -C empty symbolic-ref HEAD refs/heads/main
  contains "prompt works before the first commit" "$(prompt_in "$sh" empty | plain)" "in empty on main"
  host=$(hostname); host=${host%%.*}
  lacks "prompt hides the machine name locally" "$(prompt_in "$sh" plain | plain)" "$host in"
  contains "prompt shows the machine name over SSH" "$(prompt_in "$sh" plain SSH_CONNECTION="1 2 3 4" | plain)" "$host in plain"
  if [ -f /.dockerenv ]; then
    contains "prompt says it's in a container" "$(prompt_in "$sh" plain | plain)" "(docker)"
  else
    lacks "prompt doesn't mention containers" "$(prompt_in "$sh" plain | plain)" "(docker)"
  fi
}

