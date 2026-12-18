# Process helpers for macOS (no `timeout`, no `setsid`, bash 3.2). Source it:
#
#   source "$(dirname "$0")/lib/proc.sh"
#   run_limited 90 dart run build_runner build   # 124 when it ran out of time
#   kill_tree 1234                                # the process and all below it

# Prints every process below $1, deepest first.
_descendants() {
  local child
  for child in $(pgrep -P "$1" 2>/dev/null); do
    _descendants "$child"
    echo "$child"
  done
}

# Stops $1 and everything it started: children first, TERM, then KILL whatever
# is still alive after 3 seconds.
kill_tree() {
  local root=$1 pids p waited=0
  pids="$(_descendants "$root") $root"
  for p in $pids; do kill -TERM "$p" 2>/dev/null; done
  while (( waited < 30 )); do
    local alive=0
    for p in $pids; do kill -0 "$p" 2>/dev/null && alive=1; done
    (( alive == 0 )) && return 0
    sleep 0.1; waited=$((waited + 1))
  done
  for p in $pids; do kill -KILL "$p" 2>/dev/null; done
  return 0
}

# Runs "$@" for at most $1 seconds. On time out, stops the whole process tree,
# prints "timed out after Ns" to stderr and returns 124; otherwise returns the
# command's own exit code.
run_limited() {
  local limit=$1; shift
  "$@" &
  local pid=$! waited=0
  while kill -0 "$pid" 2>/dev/null; do
    if (( waited >= limit * 2 )); then
      kill_tree "$pid"
      wait "$pid" 2>/dev/null
      echo "timed out after ${limit}s" >&2
      return 124
    fi
    sleep 0.5; waited=$((waited + 1))
  done
  wait "$pid"
}
