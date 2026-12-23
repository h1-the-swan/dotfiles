# Runs the suites that need no other programs on a pretend guest machine: a container with only git
# and bash 3.2, as a normal user.

section "Guest machine with only git and bash"
if have docker "a guest machine"; then
  image=dotfiles-test-guest
  if out=$(docker build -q -t "$image" - < "$SOURCE/test/guest.Dockerfile" 2>&1); then
    out=$(docker run --rm -v "$REPO:/repo:ro" "$image" bash /repo/test/run install bash git tools 2>&1); code=$?
    check "passes there" "$code" 0
    if [ "$code" -eq 0 ]; then
      printf '        %s\n' "$(printf '%s\n' "$out" | tail -n 1)"
    else
      printf '%s\n' "$out" | grep -v '^  ok' | sed 's/^/    /'
    fi
  else
    fail "builds the container" "$out"
  fi
fi
