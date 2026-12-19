# Puts this project's pinned Flutter (.fvmrc, through FVM's .fvm/flutter_sdk
# link) first on PATH, so `flutter` and `dart` in the script that sources it
# are the pinned ones, never the global install. Source it before any flutter
# or dart call:
#
#   source "$(dirname "$0")/lib/flutter_env.sh"
#
# Stops the script (exit 1) when .fvmrc exists but the link is missing or
# points at another version: run `fvm use` in the project to fix it.

_flutter_env_root="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/../.." && pwd)"
if [[ -f "$_flutter_env_root/.fvmrc" ]]; then
  _flutter_env_want="$(sed -nE 's/.*"flutter"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "$_flutter_env_root/.fvmrc")"
  _flutter_env_sdk="$_flutter_env_root/.fvm/flutter_sdk"
  if [[ ! -x "$_flutter_env_sdk/bin/flutter" ]]; then
    echo "Stopped: this project pins Flutter $_flutter_env_want in .fvmrc, but .fvm/flutter_sdk is missing. Run: fvm use" >&2
    exit 1
  fi
  _flutter_env_have="$(basename "$(readlink "$_flutter_env_sdk")")"
  if [[ -n "$_flutter_env_want" && "$_flutter_env_have" != "$_flutter_env_want" ]]; then
    echo "Stopped: .fvmrc pins Flutter $_flutter_env_want but .fvm/flutter_sdk points at $_flutter_env_have. Run: fvm use" >&2
    exit 1
  fi
  export PATH="$_flutter_env_sdk/bin:$PATH"
fi
unset _flutter_env_root _flutter_env_want _flutter_env_sdk _flutter_env_have
