---
name: build-phase
description: Build one phase end to end. This one session builds the phase's features one after another, renders each new screen to a picture and compares it with its design image, checks motion and taps on the simulator, runs the gates once, pushes and reports. It builds in this session; never starts other agents unless the owner asks. Use when the owner says "build phase N". Takes the phase number (/build-phase 5), optionally a group of its features (/build-phase 7 --features orders,profile) or of its screens (/build-phase 9 --screens A1,A2).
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

Never wait on one command longer than 4 minutes. Run anything longer
(bin/gates.sh, a full test run) in the background and check it at most every 4
minutes.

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
   need them. Read code with `grep -n` and `sed -n` line ranges; open a whole
   file only when you will change most of it. Don't re-read a file you
   already read.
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
     FIX EVERY difference in this phase's screens (spacing, colours, missing
     elements, text, order), then render again. A single screen has no bottom
     bar (the shell draws it), so don't count that. A look-only difference in
     a shared widget: match the design and fix it; list it for the owner only
     if it changes behaviour or meaning. Follow the size rule in
     `.claude/rules/ui-check.md`: match the design exactly only at its own
     size; at other sizes check only that nothing breaks. Check each picture
     against the rest of `ui-check.md` too.
   - **Simulator only for what a picture can't show.** Only one simulator
     runs at a time: shut down the others first. Tablet layouts are checked on
     an iPad simulator. Before booting, turn on the on-screen keyboard with
     `defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false`.
     Never use AppleScript or System Events (macOS blocks them). On the phone
     simulator CLAUDE.md names, in the app's default language: animations and
     flashes (tab switch, image loading), the keyboard over fields and sheet
     buttons, scrolling to the end, and real taps on back and the bottom bar.
     Run the app with
     `bin/flutter_quiet.sh run -d <sim> --dart-define-from-file=<env file> --dart-define=ENABLE_FLUTTER_DRIVER_EXTENSION=true --dart-define=INITIAL_ROUTE=<route>`
     in the background and connect the Dart MCP server (`mcp__dart__dtd`
     listDtdUris, then connect). Reach each screen directly with
     `INITIAL_ROUTE` (its path from `docs/guides/routing.md`; debug builds
     only, sign-in still comes first), one run per screen, never by tapping
     to it. Taps are only for flows: use `mcp__dart__flutter_driver_command`
     to scroll, open a field or tap back / a tab, and
     `mcp__dart__get_runtime_errors` after each screen. It does not tap
     through flows (saving, confirming): widget tests cover those. No
     screenshots here unless something is wrong; then one small one
     (`xcrun simctl io <sim> screenshot <file>`, `sips -Z 600`) into
     `docs/reports/screens/phase-N/` (git-ignored).
4. When every feature is built and checked, first, for every shared widget you
   changed, run the tests of every folder that uses it
   (`grep -rl <WidgetName> lib/features test/features`), plus `test/router`.
   Just before the gates run `bin/codegen.sh` and commit any generated file
   it changed (the gates stop on an uncommitted one).
   Then run `bin/gates.sh` ONCE (run_in_background, wait for it). Fix what
   fails and re-run only if it did. If the UI check changed code, first run
   `flutter test --timeout 60s` only for the changed folders plus
   `test/router`, and `dart analyze` on the changed folders; commit
   (generated files too), then run `bin/gates.sh` once in the background
   before the push. Never run it twice.
5. Mark the phase done in `docs/PHASES.md` only when every screen of the plan
   is built (with `--features` / `--screens`: otherwise the phase stays
   `in progress` and the phase file lists what is built and what is left).
   When it is marked done: update `docs/FEATURES.md` (each feature the phase
   touched: what it does, role, screens phone and tablet, API draft, "Not
   built / decided" from the plan's answers and the owner's notes), then
   `git rm` the phase file in `docs/phases/` and its plan in `docs/plans/`
   (git history keeps them). Commit. Push only as the "Branches" line says.
   Never `main`.
6. Report in chat: per screen pass, or what failed and what was fixed; a
   separate list "owner decisions" of differences that change content or
   behaviour (never look-only ones). A look-only difference still in the
   report is unfinished work: fix it and render again before reporting;
   tool errors, anything unexpected; and the output of `bin/session_usage.sh`
   (wall time and tokens of this session), pasted as it is.
