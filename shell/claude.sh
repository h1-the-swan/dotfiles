# Starts Claude Code through the account router, on machines where
# install-claude-router has set it up. docs/claude-router.md describes it.
#
# Anything the setup leaves behind counts as set up, even if the router itself is
# gone. Starting Claude anyway could bill the wrong account, so the function
# stops instead.
if [ ! -L "$HOME/.local/bin/claude-router" ] && [ ! -e "$HOME/.local/bin/claude-router" ] &&
  [ ! -e "$HOME/.claude-work/.shared-links" ] &&
  [ ! -e "${CLAUDE_ACCOUNT_MAP:-$HOME/.config/claude-accounts.map}" ]; then
  return 0
fi

# An alias with the same name would break the definition below.
unalias claude 2>/dev/null

claude() {
  if [ ! -x "$HOME/.local/bin/claude-router" ]; then
    echo "claude: ~/.local/bin/claude-router is missing, so Claude was not started." >&2
    echo "  Run $DOTFILES/install-claude-router, or use 'command claude' to start without choosing an account." >&2
    return 1
  fi
  "$HOME/.local/bin/claude-router" claude "$@"
}
