#!/usr/bin/env bash
# Start a new app from this structure. Run it from any folder:
#
#   ~/Developer/structores/flutter_cl_riverpod/bin/new_app.sh
#
# It asks a few questions, copies the structure into a NEW folder, removes
# what the app won't use, checks the result builds, and makes the first
# commit. The structure itself is never changed. It stops before creating
# anything if the target folder already exists.
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
BASE_BRANCH="$(git -C "$BASE" rev-parse --abbrev-ref HEAD)"
BASE_SHA="$(git -C "$BASE" rev-parse --short HEAD)"
echo "Copies the structure's committed files at branch $BASE_BRANCH, commit $BASE_SHA."
if [[ "$BASE_BRANCH" != main ]]; then
  echo "WARNING: the structure is on \"$BASE_BRANCH\", not main. Switch it to main first unless you mean to copy this branch."
fi

ask() { # ask <var> <question> [default]
  local __var=$1 __q=$2 __def=${3:-} __ans
  if [[ -n "$__def" ]]; then read -r -p "$__q [$__def]: " __ans || true; else read -r -p "$__q: " __ans || true; fi
  __ans="${__ans:-$__def}"
  printf -v "$__var" '%s' "$__ans"
}
choose() { # choose <var> <question> <option1> <option2>
  local __var=$1 __q=$2 __a=$3 __b=$4 __ans
  while true; do
    echo "$__q"; echo "  1) $__a"; echo "  2) $__b"
    read -r -p "> " __ans || true
    case "$__ans" in 1) printf -v "$__var" '%s' 1; return ;; 2) printf -v "$__var" '%s' 2; return ;; esac
    echo "Type 1 or 2."
  done
}
yesno() { # yesno <var> <question>
  local __var=$1 __q=$2 __ans
  while true; do
    read -r -p "$__q (y/n): " __ans || true
    case "$__ans" in [yY]*) printf -v "$__var" '%s' y; return ;; [nN]*) printf -v "$__var" '%s' n; return ;; esac
  done
}
die() { echo "Stopped: $*" >&2; exit 1; }

# --- Questions --------------------------------------------------------------

ask NAME "App name (lowercase, used for the folder, e.g. nayeb)"
[[ "$NAME" =~ ^[a-z][a-z0-9_]*$ ]] || die "the app name must be lowercase letters, digits or _ (got \"$NAME\")."

ask PARENT "Create it inside which folder?" "$HOME/Developer/digital-logic"
PARENT="${PARENT/#\~/$HOME}"
[[ -d "$PARENT" ]] || die "the folder $PARENT does not exist."
TARGET="$PARENT/$NAME"
echo "-> The app will be created at $TARGET"
[[ -e "$TARGET" ]] && die "$TARGET already exists. Nothing was created."

ask DISPLAY "Display name (shown under the icon)" "$NAME"
ask BUNDLE "Bundle id (e.g. iq.$NAME.app)"
[[ "$BUNDLE" =~ ^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$ ]] || die "\"$BUNDLE\" is not a valid bundle id."

ask LANGS "Languages (any of: ar, en, ku; comma separated)" "ar,en"
LANGS="$(echo "$LANGS" | tr -d ' ' | tr 'A-Z' 'a-z')"
IFS=',' read -r -a LANG_LIST <<<"$LANGS"
for l in "${LANG_LIST[@]}"; do
  [[ "$l" == ar || "$l" == en || "$l" == ku ]] || die "unknown language \"$l\" (use ar, en, ku)."
done
[[ ${#LANG_LIST[@]} -gt 0 ]] || die "pick at least one language."
if [[ ${#LANG_LIST[@]} -eq 1 ]]; then
  DEFAULT_LANG="${LANG_LIST[0]}"
else
  echo "On first launch the app uses the phone's language when it is one of these;"
  echo "the person's choice in the app's settings always wins after that."
  ask DEFAULT_LANG "Language when the phone's language is not one of them ($LANGS)" "${LANG_LIST[0]}"
  DEFAULT_LANG="$(echo "$DEFAULT_LANG" | tr -d ' ' | tr 'A-Z' 'a-z')"
  [[ ",$LANGS," == *",$DEFAULT_LANG,"* ]] || die "the default language must be one of $LANGS (got \"$DEFAULT_LANG\")."
fi

yesno HAS_SIGN_IN "Does the app have sign-in?"
SIGN_IN=none
if [[ "$HAS_SIGN_IN" == y ]]; then
  choose s "Sign-in:" "Guest mode (browse first, sign in when needed)" "Sign-in required"
  [[ "$s" == 1 ]] && SIGN_IN=guest || SIGN_IN=required
fi

choose p "Phone number:" "Iraq only" "International"
[[ "$p" == 1 ]] && PHONE=iraqi || PHONE=international

yesno TABLETS "Tablets"
ask REMOTE "Git remote (Enter to skip)" ""

echo
echo "Creating $TARGET ..."

# --- Copy -------------------------------------------------------------------

# Committed files only: no build output, caches, or anyone's secrets.
mkdir -p "$TARGET"
git -C "$BASE" archive --format=tar HEAD | tar -x -C "$TARGET"
cd "$TARGET"
echo "✓ Copied the structure (committed files only)"

# Flutter is pinned in .fvmrc (copied above): link it with FVM, then every
# flutter/dart below is that version.
FVM="$(command -v fvm || { [[ -x "$HOME/fvm/bin/fvm" ]] && echo "$HOME/fvm/bin/fvm"; } || true)"
if [[ -z "$FVM" ]]; then
  echo "Stopped: FVM is not installed, and this app pins Flutter $(sed -nE 's/.*"flutter"[^"]*"([^"]+)".*/\1/p' .fvmrc) in .fvmrc." >&2
  echo "Install it (brew tap btwld/fvm && brew install btwld/fvm/fvm), then in $TARGET run: fvm use, and finish by hand." >&2
  exit 1
fi
"$FVM" use --skip-pub-get >/dev/null || die "fvm use failed in $TARGET."
source bin/lib/flutter_env.sh
echo "✓ Flutter $(sed -nE 's/.*"flutter"[^"]*"([^"]+)".*/\1/p' .fvmrc) linked with FVM"

# Helpers that edit files in place (python3 ships with macOS).
drop_marked() { # drop_marked <marker> <files...>: delete lines tagged "// new_app:<marker>"
  local marker=$1; shift
  python3 - "$marker" "$@" <<'PY'
import sys, re, os
marker, files = sys.argv[1], sys.argv[2:]
for f in files:
    if not os.path.exists(f): continue  # removed by an earlier step
    s = open(f).read()
    s = re.sub(r'[ \t]*// new_app:' + re.escape(marker) + r'-start\n.*?// new_app:' + re.escape(marker) + r'-end\n', '', s, flags=re.S)
    s = '\n'.join(l for l in s.split('\n') if not l.rstrip().endswith('// new_app:' + marker))
    open(f, 'w').write(s)
PY
}
unmark() { # remove all remaining "// new_app:..." markers, keeping the code
  python3 - "$@" <<'PY'
import sys, re, os
for f in sys.argv[1:]:
    if not os.path.exists(f): continue  # removed by an earlier step
    s = open(f).read()
    s = re.sub(r'[ \t]*// new_app:[a-z-]+-(start|end)\n', '', s)
    s = re.sub(r' // new_app:[a-z-]+', '', s)
    open(f, 'w').write(s)
PY
}
set_const() { # set_const <file> <regex> <replacement>
  python3 - "$@" <<'PY'
import sys, re
f, pat, rep = sys.argv[1:4]
s = open(f).read()
s2, n = re.subn(pat, rep, s)
if n == 0: sys.exit(f"pattern not found in {f}: {pat}")
open(f, 'w').write(s2)
PY
}
MARKED=(lib/app.dart lib/core/config/marionette_setup.dart lib/core/l10n/l10n.dart lib/core/theme/app_fonts.dart lib/router/app_router.dart lib/router/redirect.dart
        test/helpers/pump_app.dart test/helpers/render_screen.dart
        test/core/l10n/plural_strings_test.dart test/core/widgets/custom_app_bar_test.dart
        test/core/widgets/app_list_tile_test.dart test/core/theme/theme_reveal_test.dart
        test/screens/shared_states_screenshot_test.dart)

# --- Name and ids -----------------------------------------------------------

set_const lib/main.dart "const String appName = '[^']*';" "const String appName = '$DISPLAY';"
# Android: namespace, application id, MainActivity's package and folder.
sed -i '' "s/com\.example\.app/$BUNDLE/g" android/app/build.gradle
KT_DIR="android/app/src/main/kotlin/$(echo "$BUNDLE" | tr '.' '/')"
mkdir -p "$KT_DIR"
sed "s/^package com\.example\.app/package $BUNDLE/" android/app/src/main/kotlin/com/example/app/MainActivity.kt >"$KT_DIR/MainActivity.kt"
[[ "$KT_DIR" == android/app/src/main/kotlin/com/example/app ]] || rm -rf android/app/src/main/kotlin/com/example
find android/app/src/main/kotlin -type d -empty -delete
set_const android/app/src/main/AndroidManifest.xml 'android:label="[^"]*"' "android:label=\"$DISPLAY\""
# iOS: bundle id and the names under the icon.
sed -i '' "s/PRODUCT_BUNDLE_IDENTIFIER = com\.example\.app/PRODUCT_BUNDLE_IDENTIFIER = $BUNDLE/g" ios/Runner.xcodeproj/project.pbxproj
python3 - "$DISPLAY" ios/Runner/Info.plist <<'PY'
import sys, re
name, f = sys.argv[1:3]
s = open(f).read()
for key in ("CFBundleDisplayName", "CFBundleName"):
    s = re.sub(r"(<key>%s</key>\s*<string>)[^<]*(</string>)" % key, r"\g<1>%s\g<2>" % name.replace("\\", ""), s)
open(f, "w").write(s)
PY
echo "✓ Bundle id $BUNDLE, display name \"$DISPLAY\""

# --- Phone and sign-in ------------------------------------------------------

set_const lib/core/config/app_config.dart "phoneFormat = PhoneFormat\.[a-z]+;" "phoneFormat = PhoneFormat.$PHONE;"
set_const lib/core/config/app_config.dart "signIn = SignInMode\.[a-z]+;" "signIn = SignInMode.$SIGN_IN;"
[[ "$PHONE" == iraqi ]] && echo "✓ Phone: Iraq only" || echo "✓ Phone: international"
set_const lib/core/config/app_config.dart "defaultLanguage = '[a-z]+';" "defaultLanguage = '$DEFAULT_LANG';"

if [[ "$SIGN_IN" != guest ]]; then
  drop_marked guest "${MARKED[@]}"
  rm -f lib/core/session/sign_in_gate.dart lib/core/session/sign_in_gate.g.dart test/core/session/sign_in_gate_test.dart
fi
if [[ "$SIGN_IN" == none ]]; then
  drop_marked sign-in "${MARKED[@]}"
  rm -rf lib/features/auth test/features/auth
  # The route list loses its login row.
  python3 - docs/guides/routing.md <<'PY'
import sys
f = sys.argv[1]
s = open(f).read().split('\n')
open(f, 'w').write('\n'.join(l for l in s if not l.startswith('| `login` |')))
PY
  rm -f lib/core/widgets/form_fields/otp_field.dart lib/core/widgets/form_fields/resend_countdown.dart \
        lib/core/widgets/form_fields/password_form_field.dart test/core/widgets/otp_field_test.dart
  echo "✓ No sign-in: sign-in screen, OTP and password fields removed"
elif [[ "$SIGN_IN" == guest ]]; then
  echo "✓ Sign-in: guest mode (ref.requireSignIn kept)"
else
  echo "✓ Sign-in: required"
fi

# --- Tablets ----------------------------------------------------------------

if [[ "$TABLETS" == n ]]; then
  # ContentBox and context.window stay: every screen's margin comes from them.
  rm -rf test/core/layout
  rm -f lib/core/widgets/layout/two_pane.dart .claude/rules/tablets.md
  sed -i '' 's/^const appSupportsTablets = true;/const appSupportsTablets = false;/' test/helpers/screen_sizes.dart
  # iPhone only: on an iPad the app runs in iPhone size.
  sed -i '' 's/TARGETED_DEVICE_FAMILY = "1,2";/TARGETED_DEVICE_FAMILY = 1;/' ios/Runner.xcodeproj/project.pbxproj
  echo "✓ Phone only: TwoPane and tablet tests removed, iOS set to iPhone"
else
  echo "✓ Tablets: layer kept (.claude/rules/tablets.md applies)"
fi

# --- Languages --------------------------------------------------------------

has_lang() { [[ ",$LANGS," == *",$1,"* ]]; }
for l in ar en ku; do has_lang "$l" || rm -f "lib/l10n/arb/app_$l.arb"; done
# Tests written for one language ("// new_app:arabic" / "english" blocks).
has_lang ar || drop_marked arabic "${MARKED[@]}"
has_lang en || drop_marked english "${MARKED[@]}"
# The template is English when it ships (it holds the placeholder types), else
# Arabic, else Kurdish, with English's "@key" metadata copied in.
TEMPLATE="app_$( has_lang en && echo en || { has_lang ar && echo ar || echo ku; } ).arb"
# Kurdish (app_ku.arb) is the structure's own Sorani translation, kept as it
# is; check_arch.sh fails on any Kurdish string left identical to English.
if ! has_lang ku; then
  drop_marked kurdish "${MARKED[@]}"
  rm -rf lib/core/l10n/kurdish lib/l10n/ku_same_as_en.txt test/core/l10n/kurdish_dates_test.dart
  # Kurdish's body font (Vazirmatn) goes too: its pubspec block and files.
  rm -f assets/fonts/Vazirmatn-*
fi
# pubspec.yaml marks the Kurdish font block with "# new_app:kurdish-start/end":
# without Kurdish the block goes, with it only the marker lines go.
python3 - "$(has_lang ku && echo keep || echo drop)" pubspec.yaml <<'PY'
import re, sys
mode, f = sys.argv[1], sys.argv[2]
s = open(f).read()
if mode == "drop":
    s = re.sub(r'[ \t]*# new_app:kurdish-start\n.*?# new_app:kurdish-end\n', '', s, flags=re.S)
else:
    s = re.sub(r'[ \t]*# new_app:kurdish-(start|end)\n', '', s)
open(f, 'w').write(s)
PY
if [[ "$TEMPLATE" != app_en.arb ]]; then
  python3 - "$BASE/lib/l10n/arb/app_en.arb" "lib/l10n/arb/$TEMPLATE" <<'PY'
import json, sys, collections
en = json.load(open(sys.argv[1]), object_pairs_hook=collections.OrderedDict)
d = json.load(open(sys.argv[2]), object_pairs_hook=collections.OrderedDict)
out = collections.OrderedDict()
for k, v in d.items():
    out[k] = v
    if not k.startswith("@") and "@" + k in en:
        out["@" + k] = en["@" + k]
json.dump(out, open(sys.argv[2], "w"), ensure_ascii=False, indent=2)
PY
fi
set_const l10n.yaml "template-arb-file: .*" "template-arb-file: $TEMPLATE"
echo "✓ Languages: $LANGS; opens in $DEFAULT_LANG when the phone's language isn't one of them"

unmark "${MARKED[@]}"

# --- Demo screen ------------------------------------------------------------

cat > lib/features/home/presentation/screens/home_screen.dart <<'DART'
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/material.dart';

/// The app's first screen. Replace it with the real one.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.appName)),
      body: const SizedBox.shrink(),
    );
  }
}
DART
python3 - "$DISPLAY" lib/l10n/arb/*.arb <<'PY'
import json, sys, collections
name, files = sys.argv[1], sys.argv[2:]
for f in files:
    d = json.load(open(f), object_pairs_hook=collections.OrderedDict)
    d = collections.OrderedDict((k, v) for k, v in d.items()
        if not (k.startswith("preview") or k.startswith("@preview")))
    d["appName"] = name
    json.dump(d, open(f, "w"), ensure_ascii=False, indent=2)
    open(f, "a").write("\n")
PY
rm -f assets/images/jpeg/monstera.jpeg
echo "✓ Demo screen replaced with a plain Home"

# --- Build check ------------------------------------------------------------

echo "  Checking the new app builds (pub get, codegen, analyze, tests) ..."
flutter pub get >/dev/null
bin/codegen.sh >/dev/null || bin/codegen.sh
dart run app:gen_assets >/dev/null 2>&1 || true
dart format lib test >/dev/null
if ! bin/check_arch.sh >/dev/null || ! flutter analyze >/dev/null || ! flutter test >/dev/null 2>&1; then
  echo "The new app has problems. Run bin/gates.sh inside it to see them."
  exit 1
fi
echo "✓ pub get, code generation, check_arch, analyze, tests: all passed"

# --- Git --------------------------------------------------------------------

git init -q
git config core.hooksPath .githooks
git add -A
git commit -q -m "Start $DISPLAY from flutter_cl_riverpod ($BASE_BRANCH, $BASE_SHA)"
if [[ -n "$REMOTE" ]]; then
  git remote add origin "$REMOTE"
  echo "✓ First commit made, remote set to $REMOTE"
else
  echo "✓ First commit made (no remote)"
fi

cat <<EOF

Left for you:
  1. Create the release keystore and fill android/key.properties
     (android/key.properties.example shows how).
  2. Put the server addresses in env/dev.json, env/uat.json, env/prod.json.
     Until then, run on fake data with env/fake.json (debug only; test account
     in docs/guides/building.md, "Run with no backend").
  3. Open the app: cd $TARGET
  4. Fill in the "Branches" and "UI checks" lines in .claude/CLAUDE.md.
  5. How to build it, phase by phase: docs/guides/building.md
EOF
