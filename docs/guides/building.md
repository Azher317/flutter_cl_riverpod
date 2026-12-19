# Building

Always a fresh session, and one job per session. /clear after each run is
pushed and reported.

## A new phase

1. Write `docs/phases/phase-N.md`: what the phase must do and its design
   images.
2. In a fresh session, run the plan-phase skill. It writes
   `docs/plans/phase-N.md` and lists questions.
3. Answer the questions in the plan (tick them).
4. In a fresh session, run `/build-phase N`. Over 10 new screens: split with
   `--screens` or `--features`, one fresh session each.

## A small edit

A fresh session. Say what to change in plain words and name the screen. Change
the screen code, run `bin/gates.sh`, and update `docs/FEATURES.md`.

## 1–2 new features (no phase)

Write a short brief ([feature-brief.md](feature-brief.md)) with the exact
empty and error texts. Use the add-feature skill, render the screens and match
the design, then update `docs/FEATURES.md` and the API draft in
`docs/api/drafts/`.

## Run with no backend

A new app has no server yet (every `env/*.json` host is a placeholder), and a
feature waits on fake data until its backend is ready. To run the whole app on
the simulator anyway, sign-in included:

```bash
bin/flutter_quiet.sh run --dart-define-from-file=env/fake.json
```

(VS Code: the "fake backend" launch config.) Sign in with the test account:

- **Phone:** `0770 123 4567` (international format: `+964 770 123 4567`)
- **Password:** `test1234`

Any other phone or password shows the real "wrong phone or password" error.
Features on fake data (`datasources/mock/`) answer as usual; a feature already
switched to its real backend shows its error state, since there is no server.

Debug builds only: in a profile or release build the app stops at launch on
this file, and `bin/build_release.sh` refuses it. The sign-in it uses
(`lib/features/auth/data/datasources/fake/`) stays in the app; it is not
a feature's fake data and does not block a release.

### Start offline (simulator only)

To see the offline banner and the refused writes without pulling a cable,
add one switch to the fake run:

```bash
bin/flutter_quiet.sh run --dart-define-from-file=env/fake.json --dart-define=SIMULATE_OFFLINE=true
```

The app starts offline and stays offline for the whole run: the "No internet
connection" bar shows on every screen, and sign-in (a write) is refused at
once with the no-connection message. Sign in first in a normal fake run; the
restored session then opens Home offline. It works only in debug builds with
env/fake.json (`simulateOffline`, lib/core/config/debug_tools.dart); there is
no setting for it in the app, and `bin/build_release.sh` refuses a build that
names it. Cached data on a screen is covered by the tests
(test/core/storage/read_cache_test.dart): fake-data features don't go through
the network, so they never fail.

## Drive the simulator

The simulator check (build-phase step 3) drives the running app with the
`marionette` CLI ([Marionette](https://pub.dev/packages/marionette_cli) by
LeanCode, 1.0): it reads the screen as a short text list instead of a
picture, so a check costs a few hundred tokens per screen instead of a picture's
~1,500 (an estimate). Install it once: `dart pub global activate marionette_cli`.
`marionette help-ai` prints every command.

The app takes it only in a debug run that asks for it
(`--dart-define=ENABLE_MARIONETTE=true`, `lib/core/config/debug_tools.dart`);
a release build contains none of it. Which of the base's widgets it lists by
name: `lib/core/config/marionette_setup.dart`.

Every app uses the same three devices: the simulators "Dev iPhone" (iPhone 17
Pro Max, also the App Store phone size) and "Dev iPad" (iPad Pro 13", for
tablet layouts and the store iPad size), and the emulator `dev_android` (Pixel
7, API 36, Play Store). Don't create others; a one-off device is named `tmp-…`
and deleted by the job that made it. `~/.claude/scripts/devices.sh` lists strays.

```bash
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false  # before booting: real keyboard
xcrun simctl boot "Dev iPhone"                     # or: emulator -avd dev_android -no-snapshot-save
bin/flutter_quiet.sh run -d "Dev iPhone" --dart-define-from-file=env/fake.json \
  --dart-define=ENABLE_MARIONETTE=true --dart-define=INITIAL_ROUTE=/some/path   # in the background
# wait for its line "A Dart VM Service ... is available at: http://127.0.0.1:<port>/<token>=/"
marionette register app <that uri>
marionette -i app get-interactive-elements          # the screen as text: labels, field values, switch states, bounds
marionette -i app tap --text "Settings"             # exact visible text; a field's hint is not a tap target
marionette -i app tap --type PhoneFormField         # by widget type (fields, AppListTile, RoundedButton)
marionette -i app enter-text --focused --input "0770 123 4567"   # after tapping the field: the real keyboard is open
marionette -i app scroll-to --text "Last row"
marionette -i app press-back-button
marionette -i app get-logs                          # the app's log lines: ROUTE (which screen), HTTP, ❌ errors, Flutter's error reports
marionette -i app set-device-config --platform-brightness dark --text-scale 2.0   # --reset to undo
marionette unregister app                           # when done; then stop the run
```

- Read the list again after every tap: the keyboard opening moves things, so
  a tap by position from an old list lands on the wrong widget.
- The screen title is listed as a plain `Text` line; the last `ROUTE Open`
  line in `get-logs` says which screen is open for certain.
- To close the keyboard, tap a plain spot outside the field (screens built on
  `FormBody` close it that way).
- `set-device-config --platform-brightness` follows the app only while its
  theme setting is "system", as on a fresh install. The language comes from
  the app's own setting, not from here.
- One screenshot, of the end state only: `xcrun simctl io "Dev iPhone" screenshot
  <file>.png`, then `sips -Z 600`. `xcrun simctl` (`adb` on Android) is only
  for booting, installing and opening a URL (`bin/deep_link.sh`).
