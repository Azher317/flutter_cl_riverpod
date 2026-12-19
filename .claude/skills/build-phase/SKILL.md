---
name: build-phase
description: Build one planned phase, or a group of its features or screens, in this session - code, rendered screens compared with the design, simulator checks, gates, report. Use when the owner says "build phase N" (/build-phase N [--features a,b | --screens A1,A2]).
---

# Build phase N

`N` is the argument. "Build phase N" or `/build-phase N` means this session
builds the phase itself. Never start other agents unless the owner asks.

`--features a,b,c` (optional) builds only those features of the plan, as one
group of a phase built in several runs. `--screens A,B,C` (optional, the
design ids, for example A1, A2) builds only those screens of the plan the same
way. Run the groups one after the other, each in a fresh session, from a clean
branch that already holds the earlier groups.

**At most ~10 new screens per session.** Every file a session reads stays in
its context and is sent again on every call. Fixes to screens that are already
built don't count toward the 10.

The branch, the phone size, the language and the env file come from
`.claude/CLAUDE.md` (its "Branches" and "Builds" lines). With no "Branches"
line: a feature branch from `main`, pushed only when the owner says.

Run anything that may take over 4 minutes (bin/gates.sh, a full test run)
with run_in_background; you are notified when it ends, so don't poll.

## Build the phase

1. If this conversation already holds an earlier build run, stop and ask the
   owner for /clear. If `docs/plans/phase-N.md` is missing, stop and tell the
   owner to run plan-phase first. Read `docs/plans/phase-N.md`. If any
   question is unticked (`- [ ]`), stop and list them for the owner. Nothing
   else. Then count the NEW screens this run will build (all the plan's, or
   those of `--features` / `--screens`). More than 10: stop and propose groups
   of at most ~10 new screens, each to run in a fresh session as
   `/build-phase N --screens ...`. Nothing else.
2. Run `bin/cleanup.sh`. From a clean branch (as CLAUDE.md's "Branches" line
   says; `git status --porcelain` empty apart from known local edits), build
   the phase's features (with `--features`: only those) one after another in
   this session, following the plan, `add-feature` and the rules. Commit each
   feature locally when its own analyze and tests pass. Routes, strings,
   endpoints and shared mock edits follow the plan; do them as the features
   need them. Read big files in ranges (`grep -n`, then Read with
   offset/limit); re-read only what changed or left your context.
3. After each feature, check its looks in two steps.
   - **Pictures first (most of the check).** For every new screen, write a
     screenshot test in `test/screens/<screen>_screenshot_test.dart`
     (`@Tags(['screenshot'])`, `renderScreen` from
     `test/helpers/render_screen.dart`, as
     `test/screens/login_screenshot_test.dart` does): the data state, plus
     loading, empty and error with the feature's test fakes. Run
     `flutter test --tags screenshot --run-skipped test/screens/<file>`; the
     pictures land in `build/screens/<screen>-<state>.png` (the app's phone
     size and default language, real fonts and shadows). Open each next to its
     design image (`design/screens/phone/<name>.jpg`, named in the plan) and
     fix every difference in this phase's screens (spacing, colours, missing
     elements, text, order), then render again. A single screen has no bottom
     bar (the shell draws it), so don't count that. A look-only difference in
     a shared widget, or in a screen outside this phase (the sign-in screen,
     an earlier phase's screen), is part of this run: fix it without asking
     and list it in the report; ask only if it changes behaviour or meaning.
     A bug fix gets a test that fails without the fix
     ([testing.md](../../rules/testing.md) "Rules for every test"); its two
     result lines go in the report. Follow the size rule in
     `.claude/rules/ui-check.md`: match the design exactly only at its own
     size; at other sizes check only that nothing breaks. Check each picture
     against the rest of `ui-check.md` too.
   - **Simulator only for what a picture can't show.** Only one simulator
     runs at a time: shut down the others first. Use only the shared devices
     CLAUDE.md names ("Dev iPhone", "Dev iPad" for tablet layouts,
     `dev_android`); never create one. Before booting, turn on the on-screen keyboard with
     `defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false`.
     On an Android emulator: `adb shell settings put secure show_ime_with_hard_keyboard 1`.
     Never use AppleScript or System Events (macOS blocks them). On the phone
     simulator CLAUDE.md names, in the app's default language: animations and
     flashes (tab switch, image loading), the keyboard over fields and sheet
     buttons, scrolling to the end, and real taps on back and the bottom bar.
     Drive it with the `marionette` CLI, as `docs/guides/building.md`
     ("Drive the simulator") shows; no MCP server, no screenshots while you
     work. Per screen:
     1. Open it directly: run the app in the background with
        `--dart-define=ENABLE_MARIONETTE=true --dart-define=INITIAL_ROUTE=<route>`
        (its path from `docs/guides/routing.md`; debug builds only, sign-in
        still comes first), one run per screen, never by tapping to it. The
        env file is the one CLAUDE.md names, unless its host is still a
        placeholder (`*.invalid`) or the sign-in server isn't ready: then
        `env/fake.json`, and sign in with the test account from
        `docs/guides/building.md` ("Run with no backend"). Never skip this
        step because there is no backend. Wait for the `Dart VM Service` line
        itself, not for 'error': Android emulators print harmless
        `EGL Error: Success` lines. Register the `http://127.0.0.1:…` address
        it prints as-is; flutter run sets up the adb forward itself.
     2. Read the screen as text (`get-interactive-elements`), and again after
        every action: positions move when the keyboard opens.
     3. Act: scroll, open a field and type with the real keyboard open, tap
        back / a tab. It does not tap through flows (saving, confirming):
        widget tests cover those.
     4. Check `get-logs` for errors (❌ lines, `EXCEPTION CAUGHT`) and for the
        `ROUTE` line of the screen you expect.
     5. Dark mode and large text (2.0×; 3.1× on a main screen): `set-device-config` on the same run, not new
        runs; `--reset` after.
     6. One screenshot of the end state (`xcrun simctl io "Dev iPhone" screenshot`,
        `sips -Z 600`) into `docs/reports/screens/phase-N/` (git-ignored).
        On Android: `adb exec-out screencap -p > <file>.png`, then `sips -Z 600`.
     `xcrun simctl` (`adb` on Android) only to boot, install or open a URL.
4. When every feature is built and checked, first, for every shared widget you
   changed, run the tests of every folder that uses it
   (`grep -rl <WidgetName> lib/features test/features`), plus `test/router`.
   Just before the gates run `bin/codegen.sh` and commit any generated file
   it changed (the gates stop on an uncommitted one).
   If the UI check changed code, first run `flutter test --timeout 60s` only
   for the changed folders plus `test/router`, and `dart analyze` on the
   changed folders; commit (generated files too). Then run `bin/gates.sh` in
   the background. If it fails, fix it and run it again; once it passes, don't
   run it again.
5. Mark the phase done in `docs/PHASES.md` only when every screen of the plan
   is built (with `--features` / `--screens`: otherwise the phase stays
   `in progress` and the phase file lists what is built and what is left).
   When it is marked done: update `docs/FEATURES.md` (each feature the phase
   touched: what it does, role, screens phone and tablet, API draft, "Not
   built / decided" from the plan's answers and the owner's notes), then
   `git rm` the phase file in `docs/phases/` and its plan in `docs/plans/`
   (git history keeps them). Commit. Push only as the "Branches" line says.
   Never `main`.
6. Before reporting, stop every background process this run started: each
   `flutter run` (send `q`, or stop its background task by its id), log
   tails, test or gates runs still going. Shut down the simulator the run
   booted (`xcrun simctl shutdown "Dev iPhone"`). Boot an Android emulator with
   `emulator -avd dev_android -no-snapshot-save`, and shut it down with
   `adb emu kill`. Stop only what this run started.
   The report never ends with a shell still running.
7. Report in chat: per screen pass, or what failed and what was fixed; a
   separate list "owner decisions" of differences that change content or
   behaviour (never look-only ones). A look-only difference still in the
   report is unfinished work: fix it and render again before reporting;
   tool errors, anything unexpected; and the output of `bin/session_usage.sh`
   (wall time and tokens of this session), pasted as it is. If counted is over
   0.8M or peak context over 400K, say why. Run `bin/test_weakening.sh` and
   list each file it prints with one line saying why its `expect(` count
   went down; the fails-first result lines of each bug fix go here too.
