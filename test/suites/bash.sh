. "$SOURCE/test/shell-checks.sh"

test_shell bash
contains "prompt says that this is bash" "$(prompt_in bash plain | plain)" 'bash $ '
