section "tmux"
if have tmux "the tmux config"; then
  new_home
  install_here >/dev/null
  conf() { in_home tmux -L conf "$@" 2>&1; }
  check "starts without output" "$(conf new-session -d)" ""
  check "loads without errors" "$(conf source-file "$H/.tmux.conf")" ""
  check "turns the mouse on" "$(conf show-options -gv mouse)" on
  check "keeps a long history" "$(conf show-options -gv history-limit)" 50000
  # The setting is made in the background when the server starts.
  sleep 0.5
  contains "uses 256 colours" "$(conf show-options -sv default-terminal)" "-256color"
  conf kill-server >/dev/null
fi
