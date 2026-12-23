HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt SHARE_HISTORY        # open terminals see each other's commands
setopt EXTENDED_HISTORY     # save when each command ran
setopt HIST_IGNORE_ALL_DUPS # keep only the newest copy of a command
setopt HIST_IGNORE_SPACE    # leave out commands that start with a space
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY          # show a command from !! before running it

setopt AUTO_PUSHD           # cd remembers folders; cd -<Tab> lists them
setopt PUSHD_IGNORE_DUPS

setopt INTERACTIVE_COMMENTS # allow # comments in pasted commands
setopt NO_NOMATCH           # pass foo[bar] on as written when no file matches
setopt NO_BAD_PATTERN       # the same for a lone [
setopt NO_BG_NICE           # don't lower the priority of background jobs
setopt NO_HUP               # leave background jobs running on exit
setopt NO_LIST_BEEP
setopt IGNORE_EOF           # Ctrl-D doesn't close the shell
setopt COMPLETE_IN_WORD
