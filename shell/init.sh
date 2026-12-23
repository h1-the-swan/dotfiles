# Loads the shared shell files. bash/bashrc and zsh/zshrc load this first, with
# DOTFILES set to the folder of this repo.
#
# Everything here has to work in bash 3.2 as well as zsh, and stay quiet when a
# tool is missing.

. "$DOTFILES/shell/path.sh"
case $OSTYPE in
  darwin*) . "$DOTFILES/shell/mac.sh" ;;
  linux*) . "$DOTFILES/shell/linux.sh" ;;
esac
. "$DOTFILES/shell/versions.sh"
. "$DOTFILES/shell/env.sh"
. "$DOTFILES/shell/aliases.sh"
. "$DOTFILES/shell/functions.sh"
. "$DOTFILES/shell/claude.sh"
. "$DOTFILES/shell/git-info.sh"

# Last, so that it goes ahead of the folders added above.
path_prepend "$HOME/.local/bin"
