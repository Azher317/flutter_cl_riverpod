#!/usr/bin/env bash
# Stops leftover build_runner, flutter_tester, frontend_server and `flutter test`
# processes of this repo (an orphan build_runner once made codegen hang 26 min).
# Prints one line per kill, or "clean".
#
#   bin/cleanup.sh          # this repo
#   bin/cleanup.sh --here   # only this checkout (what bin/codegen.sh uses)
#
# Never touches `flutter run` (or anything it started), the Dart MCP server, the
# IDE's analysis server, or processes working in other folders.
set -uo pipefail
cd "$(dirname "$0")/.."
source bin/lib/proc.sh

here="$(pwd -P)"
# Outside git (a new app before its first commit) the repo is this folder.
if common="$(git rev-parse --git-common-dir 2>/dev/null)"; then
  repo="$(dirname "$(cd "$common" && pwd -P)")"   # the main checkout
else
  repo="$here"
fi

in_scope() {
  local dir=$1
  if [[ "${1:-}" == "" ]]; then return 1; fi
  if [[ "$mode" == here ]]; then
    [[ "$dir" == "$here" || "$dir" == "$here"/* ]]
  else
    [[ "$dir" == "$repo" || "$dir" == "$repo"/* ]]
  fi
}

# True when the process or one of its parents must be left alone.
protected() {
  local p=$1 cmd
  while [[ -n "$p" && "$p" -gt 1 ]]; do
    cmd="$(ps -o command= -p "$p" 2>/dev/null)"
    case "$cmd" in
      *"flutter_tools.snapshot run"*|*"flutter run"*|*"flutter_quiet.sh run"*) return 0 ;;
      *mcp-server*|*mcp_server*|*language-server*|*analysis_server*) return 0 ;;
    esac
    p="$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')"
  done
  return 1
}

mode=all
[[ "${1:-}" == "--here" ]] && mode=here

# This script's own parents (a shell whose command line names build_runner, for
# example) are never killed.
mine=" $$ "
p=$$
while [[ -n "$p" && "$p" -gt 1 ]]; do
  p="$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')"
  mine="$mine$p "
done

killed=0
for pid in $(pgrep -f 'build_runner|flutter_tester|frontend_server|flutter_tools\.snapshot test|/flutter test'); do
  [[ "$mine" == *" $pid "* ]] && continue
  kill -0 "$pid" 2>/dev/null || continue   # already gone with its parent
  cwd="$(lsof -a -p "$pid" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p' | head -1)"
  in_scope "$cwd" || continue
  protected "$pid" && continue
  cmd="$(ps -o command= -p "$pid" 2>/dev/null | grep -oE 'build_runner.*|flutter_tester.*|frontend_server.*|flutter_tools\.snapshot test.*|flutter test.*' | head -1 | cut -c1-60)"
  where="${cwd#"$repo"}"
  kill_tree "$pid"
  echo "killed $pid: $cmd (in ${where:-the repo root})"
  killed=1
done

[[ $killed -eq 0 ]] && echo "clean"
exit 0
