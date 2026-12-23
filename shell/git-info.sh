# Finds what the prompts show about git. Sets git_branch (empty outside a
# repo), git_changed and git_unpushed (empty or 1).
git_info() {
  local out first
  git_branch="" git_changed="" git_unpushed=""
  # LC_ALL because the words matched below are translated.
  out=$(GIT_OPTIONAL_LOCKS=0 LC_ALL=C command git status --porcelain --branch 2>/dev/null) || return 0
  first=${out%%$'\n'*}
  [ "$out" = "$first" ] || git_changed=1

  # The first line is like: ## main...origin/main [ahead 1, behind 2]
  first=${first#"## "}
  case $first in *" [ahead "*) git_unpushed=1 ;; esac
  case $first in
    "HEAD (no branch)"*)
      git_branch=$(command git rev-parse --short HEAD 2>/dev/null)
      return 0
      ;;
    "No commits yet on "*) first=${first#"No commits yet on "} ;;
    "Initial commit on "*) first=${first#"Initial commit on "} ;;
  esac
  git_branch=${first%%...*}
}
