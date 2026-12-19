#!/usr/bin/env bash
# Lists test files this branch changed (not added) whose number of expect(
# and expectLater( calls went down since main, as "before → after". A drop can
# mean a weakened test; a refactor can lower it too, so this only prints and
# never fails. build-phase's report lists each file with one line saying why
# (.claude/rules/testing.md: never weaken a test to get green).
#
#   bin/test_weakening.sh          # against main's merge-base
#   bin/test_weakening.sh <ref>    # against another branch or commit
#
# Counts the working tree, so uncommitted edits count too. Comment lines don't.
set -uo pipefail
cd "$(dirname "$0")/.."

target="${1:-main}"
git rev-parse -q --verify "$target" >/dev/null || target="origin/$target"
base="$(git merge-base HEAD "$target" 2>/dev/null)" || {
  echo "test_weakening: no merge-base with ${1:-main}" >&2
  exit 0
}

count() { grep -vE '^\s*//' | grep -oE '\bexpect(Later)?\(' | wc -l | tr -d ' '; }

found=0
# M: changed in place; R: moved (and maybe changed), compared old → new path.
while IFS=$'\t' read -r status old new; do
  [[ "$status" == R* ]] || new="$old"
  [[ -f "$new" ]] || continue
  before="$(git show "$base:$old" | count)"
  after="$(count <"$new")"
  if ((after < before)); then
    echo "$new: $before → $after expect("
    found=1
  fi
done < <(git diff --name-status -M --diff-filter=MR "$base" -- 'test/*.dart' 'test/**/*.dart')

((found)) || echo "test_weakening: no changed test lost an expect( (vs $(git rev-parse --short "$base"))"
exit 0
