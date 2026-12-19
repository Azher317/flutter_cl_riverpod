# Commands cheatsheet

The easy-to-forget commands for this project, in one place. Fuller context lives in
[README.md](README.md) and [.claude/CLAUDE.md](.claude/CLAUDE.md).

## New app

```bash
bin/new_app.sh                     # asks name, folder, ids, languages, default language, sign-in, phone, tablets
```

## Git hooks

```bash
bin/setup-hooks.sh                 # activate tracked hooks (core.hooksPath -> .githooks); run once after clone
git config --get core.hooksPath    # verify hooks are active (should print: .githooks)
```

The `pre-commit` hook runs `bin/check_arch.sh` (architecture checks). `post-checkout`
and `post-merge` rebuild the translation code when the ARBs changed.

## Run and release

Flutter is pinned in `.fvmrc` (FVM): `bin/` scripts, VS Code and Claude Code sessions use it; in a plain terminal type `fvm flutter …` / `fvm dart …` (after a clone: `fvm use`).

```bash
flutter run --dart-define-from-file=env/uat.json   # every run names its server (VS Code launch configs do this)
flutter run --dart-define-from-file=env/fake.json  # debug only: no server, fake data; sign in 0770 123 4567 / test1234 (docs/guides/building.md)
flutter run --dart-define-from-file=env/uat.json --dart-define=INITIAL_ROUTE=/some/path   # debug only: open this route after the splash / sign-in
flutter run --dart-define-from-file=env/fake.json --dart-define=ENABLE_MARIONETTE=true   # debug only: drive it with the marionette CLI (docs/guides/building.md, "Drive the simulator")
bin/build_release.sh prod appbundle                # release: prints the server, refuses placeholders and fake data
bin/build_release.sh prod ipa
```

## Checks

```bash
bin/gates.sh                       # everything CI runs, failures only; skips code that already passed
bin/check_arch.sh                  # architecture checks (also on every commit and in CI)
flutter analyze                    # includes the Riverpod lint rules (riverpod_lint plugin in analysis_options.yaml)
flutter test
```

## Session usage

```bash
bin/session_usage.sh            # tokens, calls, wall time of the newest session
bin/session_usage.sh <file>     # of one transcript (+ its subagents/)
```

## Codegen / build

```bash
bin/codegen.sh   # the only way: stops leftovers, 90 s limit, one retry
dart run build_runner watch  --delete-conflicting-outputs   # rebuild on save
dart run app:gen_assets                                     # regenerate asset constants
```




