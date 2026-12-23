# Runs install-tools with fake package managers that record what they're asked.

section "install-tools"
new_home
make_bare_path
rm -f "$BARE/zsh"
case $OSTYPE in darwin*) manager=brew ;; *) manager=apt-get ;; esac
stub "$manager" "echo \"$manager \$*\" >> '$H/log'"
stub sudo '[ "$1" = -v ] || exec "$@"'
stub fzf true
tools() { in_home PATH="$H/stubs:$BARE" "$BASH_BIN" "$REPO/install-tools" 2>&1; }

out=$(tools); check "succeeds" $? 0
nl=$'\n'
log=$(cat "$H/log" 2>/dev/null)
for tool in zsh zoxide tmux vim; do
  contains "installs $tool" "$log$nl" " $tool$nl"
done
lacks "skips tools that are already there" "$log" " fzf"
contains "says what it skipped" "$out" "already installed  fzf"

stub "$manager" 'case "$*" in *zoxide*) exit 1 ;; esac'
out=$(tools); code=$?
check "fails when a tool can't be installed" "$code" 1
contains "names the tool" "$out" "Couldn't install: zoxide"

if [ "$manager" = apt-get ]; then
  if [ "$(id -u)" = 0 ]; then
    skip non-root "stopping without sudo"
  else
    stub sudo 'exit 1'
    out=$(tools); check "stops when sudo isn't allowed" $? 1
    contains "says the config works without the tools" "$out" "works without these tools"
    rm "$H/stubs/sudo"
    out=$(tools); check "stops when there's no sudo" $? 1
    contains "says so clearly" "$out" "needs sudo"
  fi
fi
