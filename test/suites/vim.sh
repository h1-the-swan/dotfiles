# Runs real Vim in a terminal and checks how it behaves.

vim_run() { # arguments, as shell code; EXTRA_PATH goes first on PATH
  printf 'cd "%s"\nPATH="%s$PATH"\nexec vim -i NONE %s\n' "$W" "${EXTRA_PATH:-}" "$1" > "$H/run.sh"
  term_run "sh '$H/run.sh'"
}
vim_keys() { # file, keys
  printf 'call feedkeys("%s", "tx")\nqa!\n' "$2" > "$W/keys.vim"
  vim_run "-S keys.vim $1"
}
vim_value() { # file, expression
  rm -f "$W/value"
  printf 'call writefile([string(%s)], "value")\nqa!\n' "$2" > "$W/value.vim"
  vim_run "-S value.vim $1"
  cat "$W/value" 2>/dev/null
}

section "Vim"
if have vim "the Vim config" && have tmux "the Vim config"; then
  new_home
  install_here >/dev/null
  W="$H/files"
  mkdir "$W"
  printf 'def f():\n    return 1\n' > "$W/a.py"
  printf '# hi\n' > "$W/b.md"
  printf 'msg\n' > "$W/COMMIT_EDITMSG"
  for f in a.py b.md COMMIT_EDITMSG; do
    rm -f "$W/log"
    vim_run "-V1log $f -c 'qa!'"
    # E919 is a missing optional plugin. Vim logs it but doesn't show it.
    check "opens $f without errors" "$([ -f "$W/log" ] && grep -aE 'E[0-9]+:|Error detected' "$W/log" | grep -vc E919)" 0
  done
  check "uses the colour theme" "$(vim_value a.py 'get(g:,"colors_name","")')" "'Tomorrow-Night'"
  check "checks spelling in markdown" "$(vim_value b.md '&spell')" 1
  check "doesn't check spelling in code" "$(vim_value a.py '&spell')" 0
  check "checks spelling in commit messages" "$(vim_value COMMIT_EDITMSG '&spell')" 1
  printf 'plain words\n' > "$W/p.tex"
  check "checks spelling in plain .tex files" "$(vim_value p.tex '&spell')" 1
  check "marks misspellings without a background" "$(vim_value b.md 'synIDattr(hlID("SpellBad"),"bg","cterm")')" "''"

  for key in w s; do
    printf 'one\n' > "$W/$key.txt"
    vim_keys "$key.txt" "A twojj\\\\$key"
    check "jj then \\$key saves" "$(cat "$W/$key.txt")" "one two"
  done
  printf 'one\n' > "$W/u.txt"
  vim_keys u.txt 'A twojj:w\<CR>'
  vim_keys u.txt 'u:w\<CR>'
  check "can undo after reopening a file" "$(cat "$W/u.txt")" one

  mkdir "$W/sub"; echo x > "$W/sub/f"; rm -f "$W/value"
  printf 'func T(x)\ncall feedkeys("\\\\o","tx")\ncall writefile([&ft],"value")\nqa!\nendfunc\nau VimEnter * call timer_start(100,"T")\n' > "$W/keys.vim"
  vim_run "-S keys.vim sub/f"
  check "\\o opens the file's folder" "$(cat "$W/value" 2>/dev/null)" netrw
  rm -f "$W/value"
  printf 'set nomore\nredir => g:o\nsilent call feedkeys("\\\\b2\\<CR>","tx")\nredir END\ncall writefile([bufname("%%")],"value")\nqa!\n' > "$W/keys.vim"
  vim_run "-S keys.vim a.py b.md"
  check "\\b switches files" "$(cat "$W/value" 2>/dev/null)" b.md

  printf 'caf\303\251 bar\n' > "$W/y.txt"
  mkdir "$W/win" "$W/mac"
  printf '#!/bin/sh\ncat > "%s/clip.out"\n' "$W" | tee "$W/win/clip.exe" > "$W/mac/pbcopy"
  chmod +x "$W/win/clip.exe" "$W/mac/pbcopy"
  EXTRA_PATH="$W/win:" vim_keys y.txt 'viw\\y'
  check "\\y copies on WSL" "$(iconv -f UTF-16LE -t UTF-8 "$W/clip.out" 2>/dev/null)" "café"
  rm -f "$W/clip.out"
  EXTRA_PATH="$W/mac:" vim_keys y.txt 'viw\\y'
  check "\\y copies on a Mac" "$(cat "$W/clip.out" 2>/dev/null)" "café"

  printf 'if x; then\n\techo a\nfi\n' > "$W/t.sh"
  vim_keys t.sh '2Gotab\<Esc>0i\<Tab>\<Esc>:w\<CR>'
  check "keeps tabs in a file that uses them" "$(grep -c "$(printf '^\t\ttab')" "$W/t.sh")" 1
  printf 'x\n' > "$W/n.sh"
  vim_keys n.sh 'o\<Tab>y\<Esc>:w\<CR>'
  check "indents other files with 4 spaces" "$(tail -n 1 "$W/n.sh")" "    y"
  # The editorconfig plugin comes with Vim 9.0.1799 and later.
  mkdir "$W/ec"
  printf 'root=true\n[*.sh]\nindent_style=space\nindent_size=2\n' > "$W/ec/.editorconfig"
  printf 'if x\n\ty\n' > "$W/ec/e.sh"
  if [ "$(vim_value a.py 'exists(":EditorConfigReload")')" = 2 ]; then
    check ".editorconfig wins" "$(vim_value ec/e.sh '&et.&sw')" "'12'"
  else
    skip editorconfig ".editorconfig wins"
  fi
fi
