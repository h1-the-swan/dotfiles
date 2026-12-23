linked_files() { # prints where the links in the home folder lead, relative to the repo
  local f
  for f in .zshrc .vimrc .vim/colors .tmux.conf .gitignore; do
    printf '%s=%s ' "$f" "$(readlink "$H/$f" | sed "s|^$REPO/||")"
  done
}
all_links='.zshrc=zsh/zshrc .vimrc=vim/vimrc .vim/colors=vim/colors .tmux.conf=tmux/tmux.conf .gitignore=git/ignore '

section "Fresh install"
new_home
out=$(install_here); check "succeeds" $? 0
check "links the config files" "$(linked_files)" "$all_links"
contains "says what it linked" "$out" "linked  ~/.zshrc"
contains "says how to add a git identity" "$out" "git config --global user.name"
check "creates a .bashrc" "$(grep -c bash/bashrc "$H/.bashrc")" 1
check "makes bash load it at login" "$(in_home "$BASH_BIN" -lic 'alias gs' 2>/dev/null)" "alias gs='git status -sb'"
check "makes no backups" "$(find "$H" -name '*.backup.*' | wc -l | tr -d ' ')" 0

section "Second install"
before=$(snapshot "$H")
out=$(install_here); check "succeeds" $? 0
check "changes nothing" "$(snapshot "$H")" "$before"
contains "says what it skipped" "$out" "already right  ~/.zshrc"
lacks "links nothing" "$out" "linked  "

section "Install over existing files"
new_home
echo 'old zsh' > "$H/.zshrc"
echo 'old ignore' > "$H/.gitignore"
mkdir -p "$H/.vim/plugin" "$H/elsewhere"
echo 'old plugin' > "$H/.vim/plugin/x.vim"
ln -s "$H/elsewhere/tmux.conf" "$H/.tmux.conf"
printf 'export ADMIN=1\nalias mine=true' > "$H/.bashrc" # no newline at the end
printf '[user]\n\tname = Ada Example\n\temail = ada@example.com\n[pull]\n\trebase = true\n' > "$H/.gitconfig"
out=$(install_here); check "succeeds" $? 0
check "links the config files" "$(linked_files)" "$all_links"
check "backs up a file" "$(cat "$H"/.zshrc.backup.*)" "old zsh"
check "backs up the .vim folder" "$(cat "$H"/.vim.backup.*/plugin/x.vim)" "old plugin"
check "backs up a link" "$(readlink "$H"/.tmux.conf.backup.*)" "$H/elsewhere/tmux.conf"
check "backs up the git ignore file" "$(cat "$H"/.gitignore.backup.*)" "old ignore"
contains "says what it backed up" "$out" "backed up  ~/.zshrc"
check "backs up .bashrc before adding to it" "$(cat "$H"/.bashrc.backup.*)" "$(printf 'export ADMIN=1\nalias mine=true')"
check "backs up .gitconfig before adding to it" "$(in_home git config -f "$(ls "$H"/.gitconfig.backup.*)" user.email)" ada@example.com
check "keeps .bashrc and adds one line" "$(sed '$d' "$H/.bashrc")" "$(printf 'export ADMIN=1\nalias mine=true')"
check "keeps the git identity" "$(in_home git config user.email)" ada@example.com
check "lets the machine's own git settings win" "$(in_home git config pull.rebase)" true
check "adds the shared git settings" "$(in_home git config init.defaultBranch)" main
lacks "doesn't ask for an identity" "$out" "git config --global user.name"
install_here >/dev/null
check "makes no more backups when run again" "$(find "$H" -maxdepth 1 -name '*.backup.*' | wc -l | tr -d ' ')" 6

section "Move over from the old layout"
new_home
old="$T/old layout"
copy_repo "$old"
printf '[user]\n\tname = Ada Example\n\temail = ada@example.com\n[credential]\n\thelper = cache\n[credential "https://example.com"]\n\thelper =\n\thelper = store\n[help]\n\tautocorrect = 1\n[commit]\n\tgpgsign = true\n[url "https://secret@example.com"]\n\tinsteadOf = x\n' > "$old/git/gitconfig.symlink"
old_config=$(cat "$old/git/gitconfig.symlink")
ln -s "$old/git/gitconfig.symlink" "$H/.gitconfig"
ln -s "$old/zsh/zshrc.symlink" "$H/.zshrc"
ln -s "$old/atom.symlink" "$H/.atom"
ln -s "$old/ruby/gemrc.symlink" "$H/.gemrc"
ln -s "$H/gone" "$H/.not-ours"
echo 'export X=1' > "$H/.localrc"
out=$(install_here "$old"); check "succeeds" $? 0
check "removes dead links into the repo" "$(ls -A "$H" | grep -cE '^\.(atom|gemrc)')" 0
check "keeps other dead links" "$(readlink "$H/.not-ours")" "$H/gone"
check "replaces the old zsh link without a backup" "$(readlink "$H/.zshrc") $(backups .zshrc)" "$old/zsh/zshrc 0"
check "makes .gitconfig a private file" "$([ -L "$H/.gitconfig" ] && echo link || echo file)" file
check "keeps the git identity" "$(in_home git config user.name) $(in_home git config user.email)" "Ada Example ada@example.com"
# Only from ~/.gitconfig, because macOS has a helper in its system settings.
check "keeps the credential helpers" "$(in_home git config --global --get-all credential.helper; in_home git config --global --get-all credential.https://example.com.helper)" "$(printf 'cache\n\nstore')"
check "drops the other old git settings" "$(in_home git config help.autocorrect)" prompt
contains "names the dropped git settings" "$out" "commit.gpgsign help.autocorrect url.*.insteadof"
lacks "doesn't print what could be a password" "$out" secret
check "backs up the old git settings" "$(cat "$H"/.gitconfig.backup.*)" "$old_config"
check "never writes through the old link" "$(cat "$old/git/gitconfig.symlink")" "$old_config"
contains "mentions old local settings files" "$out" ".shellrc.local"
before=$(snapshot "$H"); install_here "$old" >/dev/null
check "a second run changes nothing" "$(snapshot "$H")" "$before"

section "Install from another checkout"
new_home
install_here >/dev/null
other="$T/it's \"other\""
copy_repo "$other"
out=$(install_here "$other"); check "succeeds with quotes in the path" $? 0
check "leaves one line in .bashrc" "$(grep -c bash/bashrc "$H/.bashrc")" 1
check "leaves one include in .gitconfig" "$(grep -c git/gitconfig "$H/.gitconfig")" 1
check "loads git settings from it" "$(in_home git config init.defaultBranch)" main
check "loads bash settings from it" "$(sh_run bash 'printf %s "$DOTFILES"')" "$other"

section "Unusual starting points"
new_home
mkdir -p "$H/.config/git"
printf '[user]\n\tname = Ada Example\n\temail = ada@example.com\n[pull]\n\tff = false\n' > "$H/.config/git/config"
out=$(install_here)
check "settings in ~/.config/git/config win" "$(in_home git config pull.ff)" false
check "the shared git settings still load" "$(in_home git config init.defaultBranch)" main
lacks "finds the identity there" "$out" "git has no user"
before=$(snapshot "$H"); install_here >/dev/null
check "a second run changes nothing" "$(snapshot "$H")" "$before"

old_git="$old/git/gitconfig.symlink"
new_home
ln -s "$old_git" "$H/hop"; ln -s hop "$H/.gitconfig"
install_here >/dev/null
check "never writes through a chain of links" "$(cat "$old_git")" "$old_config"
check "keeps the identity found through a chain" "$(in_home git config user.name)" "Ada Example"

new_home
mkdir -p "$H/gone/git"
ln -s "$H/gone/git/gitconfig.symlink" "$H/.gitconfig"
install_here >/dev/null
check "never creates a file through a dead old link" "$(ls -A "$H/gone/git")" ""
check "replaces the dead old link" "$(in_home git config init.defaultBranch)" main

new_home
echo '[user' > "$H/broken"; mkdir -p "$H/x/git"; mv "$H/broken" "$H/x/git/gitconfig.symlink"
ln -s "$H/x/git/gitconfig.symlink" "$H/.gitconfig"
out=$(install_here); code=$?
check "stops when the old git config can't be read" "$([ "$code" -ne 0 ] && echo yes)" yes
contains "says what it was doing" "$out" "Install stopped while moving ~/.gitconfig"
check "leaves the old link in place" "$(readlink "$H/.gitconfig")" "$H/x/git/gitconfig.symlink"

new_home
ln -s "$REPO/install" "$H/setup"
in_home "$BASH_BIN" "$H/setup" >/dev/null 2>&1
check "works when run through a link" "$(readlink "$H/.zshrc")" "$REPO/zsh/zshrc"

section "Failed install"
new_home
mkdir "$H/.bashrc"
out=$(install_here); code=$?
check "reports failure" "$([ "$code" -ne 0 ] && echo yes)" yes
check "leaves no temporary files" "$(find "$H" -maxdepth 1 -name '.dotfiles-install.*')" ""
new_home
: > "$H/file"
chmod 500 "$H"
if [ -w "$H" ]; then
  skip non-root "a folder that can't be written to"
else
  out=$(install_here); code=$?
  check "reports failure" "$([ "$code" -ne 0 ] && echo yes)" yes
  contains "says that it stopped" "$out" "Install stopped"
fi
chmod 700 "$H"
