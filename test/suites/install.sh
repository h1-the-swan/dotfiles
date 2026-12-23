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
check "keeps .bashrc and adds one line" "$(sed '$d' "$H/.bashrc")" "$(printf 'export ADMIN=1\nalias mine=true')"
check "keeps the git identity" "$(in_home git config user.email)" ada@example.com
check "lets the machine's own git settings win" "$(in_home git config pull.rebase)" true
check "adds the shared git settings" "$(in_home git config init.defaultBranch)" main
lacks "doesn't ask for an identity" "$out" "git config --global user.name"
install_here >/dev/null
check "makes no more backups when run again" "$(find "$H" -maxdepth 1 -name '*.backup.*' | wc -l | tr -d ' ')" 4

section "Move over from the old layout"
new_home
old="$T/old layout"
copy_repo "$old"
printf '[user]\n\tname = Ada Example\n\temail = ada@example.com\n[credential]\n\thelper = cache\n[credential "https://example.com"]\n\thelper =\n\thelper = store\n[help]\n\tautocorrect = 1\n' > "$old/git/gitconfig.symlink"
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
check "keeps the credential helpers" "$(in_home git config --get-all credential.helper; in_home git config --get-all credential.https://example.com.helper)" "$(printf 'cache\n\nstore')"
check "drops the other old git settings" "$(in_home git config help.autocorrect)" prompt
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

section "Failed install"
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
