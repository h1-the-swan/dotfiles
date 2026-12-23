# Runs the Claude account router with a fake claude. No real account, sign-in or
# network is used, so this says nothing about how the real program behaves.

WORK_ORG=11111111-aaaa HOME_ORG=22222222-bbbb

# Makes a home folder where both accounts are signed in. The fake claude reads
# the sign-in from its config folder and otherwise prints how it was started.
claude_home() {
  new_home
  mkdir -p "$H/.claude" "$H/.claude-work" "$H/.config" "$H/work/repo/deep" "$H/work/own" "$H/workshop"
  # The router has to run in the bash under test, wherever env finds bash.
  mkdir -p "$H/stubs"
  ln -s "$BASH_BIN" "$H/stubs/bash"
  stub claude '
dir=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
if [ "$1 $2 $3" = "auth status --json" ]; then
  cat >/dev/null
  echo asked >> "$HOME/asked"
  [ ! -f "$dir/hang" ] || sleep 60
  cat "$dir/fake-auth"
  exit
fi
echo "started config=${CLAUDE_CONFIG_DIR-unset} args=$*${CLAUDE_SECURESTORAGE_CONFIG_DIR+ other login}"
[ "$1" != -p ] || cat'
  signed_in .claude me@home.example "$HOME_ORG"
  signed_in .claude-work me@work.example "$WORK_ORG"
  write_map "# a comment" "" \
    "~/work = ~/.claude-work me@work.example org:$WORK_ORG  # the work account" \
    "~/work/own = ~/.claude" \
    "default = me@home.example org:$HOME_ORG"
}
signed_in() { # config folder, email, org
  printf '{\n  "loggedIn": true,\n  "authMethod": "claude.ai",\n  "email": "%s",\n  "orgId": "%s",\n  "orgName": "Org of %s"\n}\n' \
    "$2" "$3" "$2" > "$H/$1/fake-auth"
}
write_map() { printf '%s\n' "$@" > "$H/.config/claude-accounts.map"; }

# Runs the router in a folder: router <folder> [VAR=value...] -- <arguments>
router() {
  local dir=$1 vars; shift
  vars=()
  while [ "$1" != -- ]; do vars[${#vars[@]}]=$1; shift; done
  shift
  in_home PATH="$H/stubs:$BASE_PATH" ${vars[@]+"${vars[@]}"} "$BASH_BIN" -c 'cd "$1" && shift && exec "$@"' - \
    "$dir" "$REPO/claude/claude-router" "$@" 2>&1
}

section "Claude router: choosing the account"
if have python3 "the Claude router"; then
  claude_home
  check "a work folder uses the work account" "$(router work/repo/deep -- claude --model x 'two words')" \
    "started config=$H/.claude-work args=--model x two words"
  check "other folders use the default account" "$(router . CLAUDE_CONFIG_DIR=/elsewhere -- claude)" \
    "started config=unset args="
  check "a folder with a longer name isn't the work folder" "$(router workshop -- claude)" "started config=unset args="
  check "the closest folder in the map wins" "$(router work/own -- claude)" "started config=unset args="
  ln -s work/repo "$H/shortcut"
  check "a link into a work folder uses the work account" "$(router shortcut -- claude)" "started config=$H/.claude-work args="
  mkdir "$H/real-config"; mv "$H/.claude-work" "$H/real-config/work"; ln -s real-config/work "$H/.claude-work"
  check "the config folder is always spelled the same way" "$(router work -- claude)" \
    "started config=$H/real-config/work args="
  claude_home
  check "starts the program that VS Code names" "$(router work -- "$H/stubs/claude" --x)" "started config=$H/.claude-work args=--x"
  check "keeps standard input for Claude" "$(echo question | router work -- claude -p)" \
    "$(printf 'started config=%s args=-p\nquestion' "$H/.claude-work")"
  for dir in work workshop; do
    lacks "never takes the login from another folder ($dir)" \
      "$(router $dir CLAUDE_SECURESTORAGE_CONFIG_DIR="$H/.claude" -- claude)" "other login"
  done
  check "--which says which account a folder uses" "$(router work -- --which)" "work · me@work.example (Org of me@work.example)"
  check "--resolve works for a folder that doesn't exist" "$(router . -- --resolve "$H/work/new/one")" \
    "$(printf 'work\n%s\nme@work.example org:%s' "$H/.claude-work" "$WORK_ORG")"

  section "Claude router: checking the sign-in"
  stopped() { # name, folder, text wanted, VAR=value...
    local name=$1 dir=$2 text=$3 out code; shift 3
    out=$(router "$dir" "$@" -- claude); code=$?
    contains "$name" "$out" "$text"
    lacks "$name, and doesn't start Claude" "$out" "started config"
    check "$name, and fails" "$code" 1
  }
  signed_in .claude-work me@home.example "$WORK_ORG"
  stopped "stops on the wrong email" work "is signed in as me@home.example"
  check "still allows signing in again" "$(router work -- claude auth login)" "started config=$H/.claude-work args=auth login"
  signed_in .claude-work me@work.example "$HOME_ORG"
  stopped "stops on the wrong organization" work STOPPED
  signed_in .claude-work ME@Work.Example "$WORK_ORG"
  contains "ignores case in emails" "$(router work -- claude)" "started config"
  write_map "~/work = ~/.claude-work *@work.example" "default ="
  contains "accepts any address that fits a pattern" "$(router work -- claude)" "started config"
  signed_in .claude-work me@work.example.net "$WORK_ORG"
  stopped "a pattern has to fit the whole address" work STOPPED
  rm "$H/asked"
  router . -- claude >/dev/null
  check "doesn't ask who is signed in when nothing is expected" "$(ls "$H/asked" 2>/dev/null)" ""
  echo '{"loggedIn": false, "authMethod": "none"}' > "$H/.claude-work/fake-auth"
  out=$(router work -- claude)
  contains "starts when nobody is signed in yet" "$out" "started config=$H/.claude-work"
  contains "says who should sign in" "$out" "Sign in as *@work.example"
  echo '{"loggedIn": true, "authMethod": "api_key", "apiKeySource": "ANTHROPIC_API_KEY"}' > "$H/.claude-work/fake-auth"
  stopped "stops when an API key would be billed" work "api_key from ANTHROPIC_API_KEY"
  contains "says that signing in again won't help then" "$(router work -- claude)" "Signing in again won't help"
  printf '{"loggedIn": true, "authMethod": "api_key", "orgId": "%s"}' "$WORK_ORG" > "$H/.claude-work/fake-auth"
  write_map "~/work = ~/.claude-work org:$WORK_ORG"
  stopped "an organization only counts for a claude.ai sign-in" work STOPPED
  signed_in .claude-work me@work.example "$WORK_ORG"
  stopped "stops when a named profile would be used" work ANTHROPIC_PROFILE ANTHROPIC_PROFILE=other
  signed_in .claude-work me@home.example "$HOME_ORG"
  check "--version skips the check" "$(router work -- claude --version)" "started config=$H/.claude-work args=--version"
  contains "--version with anything else doesn't" "$(router work -- claude --version -p hi)" STOPPED
  echo 'something else' > "$H/.claude-work/fake-auth"
  stopped "stops when the answer can't be read" work "couldn't check"
  : > "$H/.claude-work/hang"
  stopped "stops when there's no answer" work "couldn't check" CLAUDE_ROUTER_TIMEOUT=1
  stub xcode-select 'exit 2'
  stopped "stops on a Mac without Python" work "xcode-select --install" OSTYPE=darwin23

  mkdir "$H/work"$'\n'
  out=$(in_home PATH="$H/stubs:$BASE_PATH" "$BASH_BIN" -c 'cd "$1" && exec "$2" claude' - "$H/work"$'\n' "$REPO/claude/claude-router" 2>&1)
  contains "stops in a folder with a newline in its name" "$out" "contains a newline"
  lacks "stops in a folder with a newline in its name, and doesn't start Claude" "$out" "started config"

  section "Claude router: the override"
  claude_home
  check "CLAUDE_ACCOUNT picks the default account" "$(router work CLAUDE_ACCOUNT=default -- claude)" "started config=unset args="
  check "CLAUDE_ACCOUNT picks the work account" "$(router . CLAUDE_ACCOUNT=work -- claude)" "started config=$H/.claude-work args="
  contains "--which mentions the override" "$(router . CLAUDE_ACCOUNT=work -- --which)" "(override; this folder belongs to default)"
  stopped "stops on an unknown account" . "Labels: default work" CLAUDE_ACCOUNT=other
  signed_in .claude-work me@home.example "$HOME_ORG"
  stopped "checks the sign-in of the chosen account" . "CLAUDE_ACCOUNT=work claude auth login" CLAUDE_ACCOUNT=work

  section "Claude router: problems with the account map"
  claude_home
  write_map "~/work ~/.claude-work"; stopped "stops on a line without =" . "line 1 has no '='"
  write_map "" "~/work ="; stopped "stops on a folder without a config folder" . "line 2"
  write_map "default = a@b" "default = c@d"; stopped "stops on a second default line" . "line 2"
  write_map "work = ~/.claude-work"; stopped "stops on a folder that isn't a full path" . "line 1"
  write_map "~/work/../x = ~/.claude-work"; stopped "stops on a path with .." . "line 1"
  write_map "~/work = ~/.claude-work" "~/work = ~/.claude"; stopped "stops when a folder has two rules" work "second rule"
  write_map "~/work = ~/.claude-work" "~/work = ~/.claude-work nobody@work.example"
  stopped "stops on a second rule that adds a sign-in" work "second rule"
  write_map "# nothing here" ""; stopped "stops on a map without rules" . "no rules"
  write_map "default = org:"; stopped "stops on an organization without an ID" . "line 1"
  write_map "~/work = ~/.claude-default"; stopped "stops on a second account called default" . "line 1"
  write_map "~/work = ~/.claude-gone"; stopped "stops when the config folder is missing" work "does not exist"
  printf '~/work = ~/.claude-work\r\ndefault = me@home.example' > "$H/.config/claude-accounts.map"
  check "reads Windows line endings and a last line without a newline" "$(router work -- claude)" "started config=$H/.claude-work args="
  signed_in .claude other@home.example "$HOME_ORG"
  stopped "applies a last line without a newline" . STOPPED
  rm "$H/.config/claude-accounts.map"
  stopped "stops when there's no map" . "no map at"

  section "Claude status line"
  # Prints the status line of a session in a folder: status <folder> [VAR=value...]
  status() {
    local dir=$1; shift
    printf '{"workspace": {"project_dir": "%s"}, "model": {"display_name": "Model 1"}}' "$H/$dir" |
      in_home PATH="$H/stubs:$BASE_PATH" "$@" "$REPO/claude/claude-account-status" ${notice:+--notice} 2>&1 | plain
  }
  account_file() { # .claude.json, email, organization, its ID
    printf '{"oauthAccount": {"emailAddress": "%s", "organizationName": "%s", "organizationUuid": "%s"}}' \
      "$2" "$3" "$4" > "$H/$1"
  }
  notice=""
  claude_home
  account_file .claude.json me@home.example Home "$HOME_ORG"
  account_file .claude-work/.claude.json me@work.example Work "$WORK_ORG"
  in_work="CLAUDE_CONFIG_DIR=$H/.claude-work"
  check "shows the default account" "$(status workshop)" " DEFAULT  me@home.example (Home)  ·  Model 1"
  check "shows the work account" "$(status work/repo "$in_work")" " WORK  me@work.example (Work)  ·  Model 1"
  contains "warns when a session started without the router" "$(status work/repo)" "this folder belongs to work"
  contains "notes an override" "$(status workshop "$in_work" CLAUDE_ACCOUNT=work)" "override: this folder belongs to default"
  contains "warns when the override isn't in effect" "$(status work CLAUDE_ACCOUNT=work)" "CLAUDE_ACCOUNT=work, but this session uses default"
  for name in ANTHROPIC_API_KEY ANTHROPIC_PROFILE CLAUDE_CODE_USE_BEDROCK; do
    out=$(status workshop $name=1)
    contains "shows $name" "$out" "$name from the environment"
    contains "warns about $name" "$out" "should use me@home.example"
  done
  lacks "ignores a cloud provider that's turned off" "$(status workshop CLAUDE_CODE_USE_BEDROCK=0)" BEDROCK
  out=$(status workshop ANTHROPIC_BASE_URL=http://me:secret@proxy.example/x)
  contains "warns when requests go to another server" "$out" "ANTHROPIC_BASE_URL sends requests to proxy.example"
  lacks "doesn't show a password in that address" "$out" secret
  lacks "doesn't warn about Anthropic's own server" "$(status workshop ANTHROPIC_BASE_URL=https://api.anthropic.com)" BASE_URL
  account_file .claude-work/.claude.json ME@work.example Work "$WORK_ORG"
  lacks "ignores case in emails" "$(status work "$in_work")" "should use"
  account_file .claude-work/.claude.json me@home.example Home "$WORK_ORG"
  contains "warns when the wrong account signs in during a session" "$(status work "$in_work")" "should use me@work.example"
  account_file .claude-work/.claude.json me@work.example Work "$HOME_ORG"
  contains "warns about the wrong organization" "$(status work "$in_work")" "should use me@work.example"
  contains "checks the account that an override chose" "$(status workshop "$in_work" CLAUDE_ACCOUNT=work)" "should use me@work.example"
  account_file .claude-work/.claude.json me@work.example 'Wo\u001b[31mrk\nX' "$WORK_ORG"
  check "leaves control characters out" "$(notice=; status work "$in_work" | grep -c "Wo.\[31mrk X")" 1
  account_file .claude-work/.claude.json me@work.example Work "$WORK_ORG"
  notice=1
  check "the startup notice names the account" "$(status work "$in_work")" '{"systemMessage": "Billing account: work \u00b7 me@work.example (Work)"}'
  contains "the startup notice warns too" "$(status work)" "WARNING: this folder belongs to work"
  notice=""
  echo skills > "$H/.claude-work/.shared-links"
  ln -s ../.claude/skills "$H/.claude-work/skills"
  lacks "is quiet while shared files are links" "$(status work "$in_work")" linked
  rm "$H/.claude-work/skills"; mkdir "$H/.claude-work/skills"
  contains "warns when a shared file is no longer a link" "$(status work "$in_work")" "no longer linked to ~/.claude: skills"
  rm "$H/.config/claude-accounts.map"
  contains "warns when there's no map" "$(status workshop)" "no map at"
fi
