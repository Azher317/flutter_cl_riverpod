#!/usr/bin/env bash
# Release build that always names its server.
#   bin/build_release.sh <dev|uat|prod> <appbundle|apk|ipa> [extra flutter args]
# Stops if the env file is missing or its API_HOST is still a placeholder, on
# env/fake.json (debug-only, no server) and while fake data is in the app,
# and prints the server before building.
set -euo pipefail
cd "$(dirname "$0")/.."
source bin/lib/flutter_env.sh   # the Flutter pinned in .fvmrc

env_name="${1:-}"; target="${2:-}"
if [[ -z "$env_name" || -z "$target" ]]; then
  echo "Usage: bin/build_release.sh <dev|uat|prod> <appbundle|apk|ipa> [flutter args]"
  exit 1
fi
shift 2

if [[ "$env_name" == fake ]]; then
  echo "Stopped: env/fake.json runs the app with no server, on fake data, in debug"
  echo "builds only (flutter run). A release names a real server: dev, uat or prod."
  exit 1
fi

file="env/$env_name.json"
[[ -f "$file" ]] || { echo "Stopped: $file does not exist."; exit 1; }

host="$(sed -n 's/.*"API_HOST"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$file")"
if [[ -z "$host" || "$host" == *.invalid ]]; then
  echo "Stopped: API_HOST in $file is not set (\"$host\")."
  exit 1
fi

mocks="$(find lib -path '*/datasources/mock/*' -name '*.dart' 2>/dev/null)"
if [[ -n "$mocks" ]]; then
  echo "Stopped: fake data is still in the app. Switch these features to the real"
  echo "backend and delete the mock files first:"
  echo "$mocks" | sed 's/^/  /'
  exit 1
fi

echo "Building $target for $env_name: $host"
flutter build "$target" --release --dart-define-from-file="$file" "$@"
