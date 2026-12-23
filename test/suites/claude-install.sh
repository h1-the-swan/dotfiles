# Runs install-claude-router in throwaway homes, with a fake claude.

install_router() { in_home PATH="$H/stubs:$BASE_PATH" "$@" "$BASH_BIN" "$REPO/install-claude-router" 2>&1; }
setting() { # python expression using s, the parsed settings.json
  python3 -c 'import json, sys; s = json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$H/.claude/settings.json" "$1"
}
status_command='~/.local/bin/claude-account-status'

section "install-claude-router"
if have python3 "install-claude-router"; then
  new_home
  install_here >/dev/null
  check "install leaves Claude alone" "$(ls -d "$H/.claude" "$H/.claude-work" "$H/.local/bin/claude-router" 2>/dev/null)" ""

  new_home
  stub claude 'echo "started config=${CLAUDE_CONFIG_DIR-unset} args=$*"'
  mkdir -p "$H/.claude/skills/mine" "$H/.claude/.claude-manager" "$H/.claude/projects"
  echo secret > "$H/.claude/.credentials.json"
  tap='node ~/.claude/.claude-manager/session-start-tap.js'
  printf '{"theme": "dark", "hooks": {"SessionStart": [{"matcher": "", "hooks": [{"type": "command", "command": "%s"}]}]}, "name": "café"}' \
    "$tap" > "$H/.claude/settings.json"
  chmod 600 "$H/.claude/settings.json"
  old_settings=$(cat "$H/.claude/settings.json")
  out=$(install_router); check "succeeds" $? 0
  check "links the scripts" "$(readlink "$H/.local/bin/claude-router") $(readlink "$H/.local/bin/claude-account-status")" \
    "$REPO/claude/claude-router $REPO/claude/claude-account-status"
  check "shares settings and skills" "$(cd "$H/.claude-work" && ls -d settings.json CLAUDE.md skills/mine)" \
    "$(printf 'CLAUDE.md\nsettings.json\nskills/mine')"
  check "keeps sign-ins and conversations separate" "$(cd "$H/.claude-work" && ls -d .credentials.json .claude.json projects history.jsonl 2>/dev/null)" ""
  check "only the user can open the work config folder" "$(ls -ld "$H/.claude-work" | cut -c1-10)" "drwx------"
  check "adds the status line" "$(setting 's["statusLine"]["command"]')" "$status_command"
  check "adds the startup notice and keeps Claude Code Manager's hook" \
    "$(setting '[h["command"] for e in s["hooks"]["SessionStart"] for h in e["hooks"]]')" "['$tap', '$status_command --notice']"
  check "keeps other settings" "$(setting 's["theme"]') $(grep -c café "$H/.claude/settings.json")" "dark 1"
  check "keeps the file's permissions" "$(ls -l "$H/.claude/settings.json" | cut -c1-10)" "-rw-------"
  check "backs up settings.json" "$(cat "$H"/.claude/settings.json.backup.*)" "$old_settings"
  contains "says how to write the map" "$out" "claude-accounts.map"
  contains "says how to sign in" "$out" "CLAUDE_ACCOUNT=work"
  contains "says how to set up VS Code" "$out" "\"claudeCode.claudeProcessWrapper\": \"$H/.local/bin/claude-router\""
  mkdir -p "$H/work" "$H/.config"; echo '~/work = ~/.claude-work' > "$H/.config/claude-accounts.map"
  check "the installed router works" "$(in_home PATH="$H/stubs:$BASE_PATH" "$H/.local/bin/claude-router" --resolve "$H/work" | head -n 1)" work

  before=$(snapshot "$H")
  out=$(install_router); check "succeeds again" $? 0
  check "a second run changes nothing" "$(snapshot "$H")" "$before"

  rm "$H/.claude-work/settings.json"; echo '{}' > "$H/.claude-work/settings.json"
  out=$(install_router)
  contains "says when a shared file has to be merged" "$out" "~/.claude-work/settings.json"
  check "doesn't overwrite it" "$(cat "$H/.claude-work/settings.json")" '{}'
  check "keeps it on the list of shared files" "$(grep -cx settings.json "$H/.claude-work/.shared-links")" 1

  section "install-claude-router with other status lines"
  new_home
  install_router >/dev/null
  check "only the user can read a new settings.json" "$(ls -l "$H/.claude/settings.json" | cut -c1-10)" "-rw-------"
  new_home
  mkdir -p "$H/.claude" "$H/dots"
  echo '{"statusLine": {"type": "command", "command": "mine"}}' > "$H/dots/settings.json"
  ln -s "$H/dots/settings.json" "$H/.claude/settings.json"
  out=$(install_router)
  check "keeps a status line of my own" "$(setting 's["statusLine"]["command"]')" mine
  contains "says that it kept it" "$out" "already has a status line"
  check "leaves no temporary files" "$(ls "$H/dots")" settings.json
  check "keeps settings.json as a link" "$(readlink "$H/.claude/settings.json")" "$H/dots/settings.json"

  refuses() { # name, text wanted, VAR=value...
    local name=$1 text=$2 before out code; shift 2
    before=$(snapshot "$H")
    out=$(install_router "$@"); code=$?
    contains "$name" "$out" "$text"
    check "$name, and fails" "$code" 1
    check "$name, and changes nothing" "$(snapshot "$H")" "$before"
  }
  new_home
  mkdir -p "$H/.claude/.claude-manager"
  echo '{}' > "$H/.claude/.claude-manager/statusline-inner.json"
  refuses "stops while live quota is on" "live quota"
  rm "$H/.claude/.claude-manager/statusline-inner.json"
  echo '{"statusLine": {"command": "node \"/x/.claude-manager/statusline-tap.js\""}}' > "$H/.claude/settings.json"
  refuses "stops while live quota's status line is set" "live quota"
  echo '{"theme": ' > "$H/.claude/settings.json"
  refuses "stops when settings.json can't be read" "settings.json"
  rm "$H/.claude/settings.json"
  stub xcode-select 'exit 2'
  refuses "stops on a Mac without Python" "xcode-select --install" OSTYPE=darwin23
fi
