# Prompt, for example: machine in folder on branch with unpushed (docker)
# The format comes from https://github.com/ehrenmurdick/config

_update_prompt() {
  git_info
  _prompt_git=""
  if [[ -n $git_branch ]]; then
    local color=green
    [[ -z $git_changed ]] || color=red
    _prompt_git=" on %B%F{$color}${git_branch//\%/%%}%f%b"
    [[ -z $git_unpushed ]] || _prompt_git+=" with %B%F{magenta}unpushed%f%b"
  fi
  # Name the terminal window after the machine.
  case $TERM in
    xterm*|rxvt*|tmux*|screen*) print -Pn '\e]2;%m\a' ;;
  esac
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _update_prompt

# zsh fills in $_prompt_git when it shows the prompt and doesn't run commands
# found inside it, so a branch name can't run anything.
setopt PROMPT_SUBST
PROMPT=$'\n'
[[ -z ${SSH_CONNECTION:-} ]] || PROMPT+='%m '
PROMPT+='in %B%F{cyan}%1~%f%b$_prompt_git'
[[ ! -f /.dockerenv ]] || PROMPT+=' (docker)'
PROMPT+=$'\n› '
