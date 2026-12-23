# Puts a folder ahead of the system folders on PATH. If it's already ahead of
# them it stays where it is, so that an active virtualenv keeps its place and
# loading the config again changes nothing.
path_prepend() {
  local dir ahead=":$PATH:" rest=":$PATH:"
  for dir in /usr/local/sbin /usr/local/bin /usr/sbin /usr/bin /sbin /bin; do
    [ "$dir" = "$1" ] || ahead="${ahead%%":$dir:"*}:"
  done
  case $ahead in *":$1:"*) return 0 ;; esac

  while :; do
    case $rest in
      *":$1:"*) rest="${rest%%":$1:"*}:${rest#*":$1:"}" ;;
      *) break ;;
    esac
  done
  rest=${rest#:}
  rest=${rest%:}
  export PATH="$1${rest:+:$rest}"
}
