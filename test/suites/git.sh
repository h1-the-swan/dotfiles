section "git"
new_home
install_here >/dev/null
repo_before=$(snapshot "$REPO")
in_home git config --global user.name "Ada Example"
in_home git config --global user.email ada@example.com
check "git config --global leaves the repo unchanged" "$(snapshot "$REPO")" "$repo_before"
check "git config --global takes effect" "$(in_home git config user.name)" "Ada Example"

in_home git init -q one
branch=$(in_home git -C one symbolic-ref --short HEAD)
case $(in_home git --version) in
  *" 1."* | *" 2."[0-9].* | *" 2."1[0-9].* | *" 2."2[0-7].*) skip git-2.28 "new repos start on main" ;;
  *) check "new repos start on main" "$branch" main ;;
esac
in_home git -C one commit -q --allow-empty -m first
in_home git clone -q one two
in_home git -C one commit -q --allow-empty -m theirs
in_home git -C two commit -q --allow-empty -m ours
before=$(in_home git -C two rev-parse HEAD)
out=$(in_home git -C two pull 2>&1); code=$?
check "git pull stops when the branches have diverged" "$([ "$code" -ne 0 ] && in_home git -C two rev-parse HEAD)" "$before"

out=$(in_home git -C one sttaus < /dev/null 2>&1)
lacks "a mistyped command isn't run without asking" "$out" "On branch"
check "the co alias works" "$(in_home git -C one co -q -b topic; in_home git -C one symbolic-ref --short HEAD)" topic
mkdir -p "$H/one/.claude"; touch "$H/one/.claude/settings.local.json"
check "ignores the listed files everywhere" "$(in_home git -C one status --porcelain)" ""
in_home git config --global init.defaultBranch trunk
check "a machine's own settings win" "$(in_home git config init.defaultBranch)" trunk
