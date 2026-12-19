#!/usr/bin/env bash
# Every check CI runs, in the same order, showing only what failed.
#
#   bin/gates.sh          # skips when this exact code already passed
#   bin/gates.sh --force  # run anyway
#
# A pass is remembered by the code's content (git rev-parse HEAD^{tree}), not
# the commit id, in $(git rev-parse --git-common-dir)/gates_passed. So a merge
# or another branch whose content already passed skips too. The skip only
# applies to a clean working tree (no uncommitted changes), so it never hides
# a change that wasn't checked. If pub get or codegen changes files, it fails
# with "commit generated files first" so the stamp always names committed code.
set -uo pipefail
cd "$(dirname "$0")/.."

common="$(git rev-parse --git-common-dir 2>/dev/null || echo .git)"
stamp="$(cd "$common" 2>/dev/null && pwd)/gates_passed"
tree="$(git rev-parse 'HEAD^{tree}' 2>/dev/null || echo none)"
clean=0
[[ -z "$(git status --porcelain 2>/dev/null)" ]] && clean=1

if [[ "${1:-}" != "--force" && $clean -eq 1 && -f "$stamp" ]] && grep -qx "$tree" "$stamp"; then
  echo "Skipped: this code (tree ${tree:0:7}) already passed every check (--force to rerun)."
  exit 0
fi

before="$(git status --porcelain 2>/dev/null | shasum)"
log="$(mktemp -t gates)"
trap 'rm -f "$log"' EXIT
failed=0
start_all=$SECONDS

# run_limited <secs> <cmd...> and kill_tree: stop the whole process tree on a
# time out (macOS has no `timeout`).
source bin/lib/proc.sh
source bin/lib/flutter_env.sh   # the Flutter pinned in .fvmrc

step() {
  local name=$1 limit=$2; shift 2
  printf '%-16s' "$name"
  local t0=$SECONDS
  if run_limited "$limit" "$@" >"$log" 2>&1; then
    echo "ok ($((SECONDS - t0))s)"
  else
    echo "FAILED ($((SECONDS - t0))s)"
    grep -vE '^\s*$' "$log" | tail -40 | sed 's/^/    /'
    failed=1
  fi
}

# bin/codegen.sh owns the limits (90 s, then 300 s after clearing the cache).
codegen() { bin/codegen.sh >"$log" 2>&1; }

# Leftover build_runner or test processes of this repo make codegen and tests
# hang: stop them first.
printf '%-16s%s\n' "cleanup" "$(bin/cleanup.sh | paste -sd ';' -)"
step "pub get"      300 flutter pub get
step "check_arch"    60 bin/check_arch.sh
printf '%-16s' "codegen"
t0=$SECONDS
if codegen; then echo "ok ($((SECONDS - t0))s)"; else echo "FAILED ($((SECONDS - t0))s)"; tail -40 "$log" | sed 's/^/    /'; failed=1; fi
# Codegen (or pub get's translations) changed tracked files: the stamp would
# name a commit that doesn't hold them. Stop; the caller commits, then re-runs.
if [[ "$(git status --porcelain 2>/dev/null | shasum)" != "$before" ]]; then
  echo "FAILED: commit generated files first (pub get / codegen changed files):"
  git status --porcelain | sed 's/^/    /'
  echo "Commit them, then run bin/gates.sh again."
  exit 1
fi
step "analyze"      300 flutter analyze   # includes riverpod_lint (analysis_options.yaml plugins)

printf '%-16s' "tests"
t0=$SECONDS
if run_limited 900 flutter test --timeout 60s --reporter=expanded >"$log" 2>&1; then
  echo "ok ($(grep -oE '\+[0-9]+' "$log" | tail -1 | tr -d '+') passed, $((SECONDS - t0))s)"
else
  echo "FAILED ($((SECONDS - t0))s)"
  grep -vE '^\s*$' "$log" | tail -60 | sed 's/^/    /'
  failed=1
fi

printf '%-16s%ss\n' "total" "$((SECONDS - start_all))"
if [[ $failed -eq 0 ]]; then
  # Keep the last 50 passes, so switching between branches keeps each one.
  if [[ $clean -eq 1 ]]; then
    { [[ -f "$stamp" ]] && grep -vx "$tree" "$stamp"; echo "$tree"; } | tail -50 >"$stamp.tmp" && mv "$stamp.tmp" "$stamp"
  fi
  echo "All checks passed."
else
  echo "Some checks failed."
fi
exit $failed
