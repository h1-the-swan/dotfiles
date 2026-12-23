# git for use in prompts, which run it in every folder I enter. A repo's own
# config can name commands for git to run, so turn off the parts of that which
# git status uses. Filters can still run in a repo that came with its own .git
# folder, such as one from an archive. LC_ALL is set because git_info matches
# words that git translates.
_prompt_git() {
  GIT_OPTIONAL_LOCKS=0 LC_ALL=C command git -c safe.bareRepository=explicit \
    -c core.fsmonitor=false "$@" 2>/dev/null
}

# Finds what the prompts show about git. Sets git_branch (empty outside a
# repo), git_changed and git_unpushed (empty or 1).
git_info() {
  local out first
  git_branch="" git_changed="" git_unpushed=""
  out=$(_prompt_git status --porcelain --branch) || return 0
  first=${out%%$'\n'*}
  [ "$out" = "$first" ] || git_changed=1

  # The first line is like: ## main...origin/main [ahead 1, behind 2]
  first=${first#"## "}
  case $first in *" [ahead "*) git_unpushed=1 ;; esac
  case $first in
    "HEAD (no branch)"*)
      git_branch=$(_prompt_git rev-parse --short HEAD)
      return 0
      ;;
    "No commits yet on "*) first=${first#"No commits yet on "} ;;
    "Initial commit on "*) first=${first#"Initial commit on "} ;;
  esac
  git_branch=${first%%...*}
}
