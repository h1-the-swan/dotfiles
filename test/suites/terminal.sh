# Types into real shells in a terminal.

prompt_ready() { term_wait "$1" "›" || fail "zsh shows a prompt" "$(term_screen "$1")"; }
line() { term_type "$1" "$2"; term_key "$1" Enter; }

if have tmux "typing at the prompt"; then
  section "bash in a terminal"
  new_home
  install_here >/dev/null
  mkdir -p "$H/code/first project" "$H/code/second"
  term_open bash "$BASH_BIN -i"
  term_wait bash 'in ~'
  term_type bash 'c fir'; term_key bash Tab; term_wait bash 'project/'; term_key bash Enter
  line bash 'pwd'
  sees "c completes project names" bash "$H/code/first project"

  if have zsh "typing at the zsh prompt"; then
    section "zsh in a terminal"
    term_open a "zsh -i"; term_open b "zsh -i"
    prompt_ready a; prompt_ready b
    # Wait for each completion: a Tab with more keys behind it counts as a paste.
    term_type a 'c sec'; term_key a Tab; term_wait a 'c second'; term_key a Enter
    line a 'pwd'
    sees "c completes project names" a "$H/code/second"
    line a 'cd /; echo CamelCase > ~/CamelCase'
    term_type a 'cat ~/camelc'; term_key a Tab
    sees "completion ignores case" a 'cat ~/CamelCase'
    term_key a Enter

    line a 'echo pip foo[bar] # a comment'
    sees "runs square brackets and comments as pasted" a "$(printf '\npip foo[bar]\n')"
    line a 'gitt'
    sees "doesn't offer to correct commands" a "not found"
    line a 'clear'

    line a 'echo first-$((1+1))'; line a 'echo other'
    sees "runs commands" a first-2
    line a clear
    term_type a 'echo fir'; term_key a Up; term_key a Enter
    sees "the up arrow searches for what's typed" a first-2
    line b true
    term_type b 'echo fir'; term_key b Up; term_key b Enter
    sees "history is shared between open terminals" b first-2
    line b clear
    # Escape goes to vi command mode, where 0 and x delete the first letter.
    term_type b 'xecho vi-$((2+2))'; term_key b Escape; sleep 0.6; term_type b 0x; term_key b Enter
    sees "has vi keys" b vi-4

    make_bare_path
    if sh_run zsh 'command -v fzf' PATH="$BARE" >/dev/null; then
      # On a Mac the config finds Homebrew's fzf whatever PATH says.
      skip "way to hide fzf" "Ctrl-R searches history without fzf"
    else
      term_open bare "env PATH='$BARE' $(command -v zsh) -i"
      prompt_ready bare
      term_key bare C-r
      sees "Ctrl-R searches history without fzf" bare "bck-i-search"
    fi

    if have fzf "Ctrl-R with fzf"; then
      term_open fzf "zsh -i"; prompt_ready fzf
      term_key fzf C-r
      sees "Ctrl-R opens fzf" fzf "/"
      term_type fzf 'first-'
      sleep 1
      term_key fzf Enter; sleep 1; term_key fzf Enter
      sees "Ctrl-R finds a command with fzf" fzf first-2
    fi
    if have zoxide "jumping with zoxide"; then
      mkdir -p "$H/deep/down/target-folder"
      term_open z "zsh -i"; prompt_ready z
      line z 'cd ~/deep/down/target-folder'; line z 'cd /'; line z 'clear; z target; pwd'
      sees "z jumps to a visited folder" z "$H/deep/down/target-folder"
    fi
    if [ -n "$(find /usr/share /usr/local/share /opt/homebrew/share -maxdepth 2 -name zsh-autosuggestions.zsh 2>/dev/null)" ]; then
      term_open s "zsh -i"; prompt_ready s
      line s clear
      term_type s 'echo firs'
      sees "suggests commands from history" s 'echo first-$((1+1))'
      term_key s Right; term_key s Enter
      sees "the right arrow accepts a suggestion" s first-2
    else
      skip zsh-autosuggestions "suggestions from history"
    fi
  fi
fi
