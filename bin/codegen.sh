#!/usr/bin/env bash
# The only way to run codegen (build_runner) in this repo.
#
# Stops leftover build_runner and test processes in this checkout first, then
# builds with a 90 s limit. On a time out it clears .dart_tool/build (a stuck
# or corrupt build cache is the usual cause) and retries once with 300 s.
# Prints build_runner's last 2 lines, or its last 40 when it fails.
set -uo pipefail
cd "$(dirname "$0")/.."
source bin/lib/proc.sh
source bin/lib/flutter_env.sh   # the Flutter pinned in .fvmrc

bin/cleanup.sh --here >/dev/null
log="$(mktemp -t codegen)"
trap 'rm -f "$log"' EXIT

run_limited 90 dart run build_runner build --delete-conflicting-outputs >"$log" 2>&1
rc=$?
if [[ $rc -eq 124 ]]; then
  echo "codegen timed out after 90s: clearing .dart_tool/build and retrying once"
  rm -rf .dart_tool/build
  run_limited 300 dart run build_runner build --delete-conflicting-outputs >"$log" 2>&1
  rc=$?
fi

if [[ $rc -eq 0 ]]; then
  grep -vE '^\s*$' "$log" | tail -2
else
  grep -vE '^\s*$' "$log" | tail -40
  echo "codegen FAILED (exit $rc)"
fi
exit $rc
