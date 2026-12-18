---
paths:
  - "test/**"
  - "lib/features/**"
---

# Testing: the minimum for every feature

What a feature ships with:

## Where

`test/features/<feature>/`, mirroring `lib/features/<feature>/`
(`data/repositories/..._test.dart`, `presentation/screens/..._test.dart`).
Helpers live in [test/helpers/](../../test/helpers/): `pumpApp` (with `textScale`),
`testAtScreenSizes`, `testWidgetAtSizes` and `recordHaptics`.

## What

| Layer | Must cover |
|---|---|
| Repository | Success, and every failure path the data source can throw (each maps to its `Failure`). |
| Notifier | Each action: loading, then data, or the `Failure` from a `Left`. |
| Screen | Loading, error (with retry), empty and success, each as its own test, plus one interaction (a tap, a submit). |
| Languages | Each screen once in every language file the app ships (`lib/l10n/arb/`): `pumpApp(..., locale: Locale('en'))` and the default Arabic; Kurdish when the app ships it. Assert one real string per language. |
| Theme | Screens with custom colours or images also run once with `themeMode: ThemeMode.dark`. |
| Sizes | Screens use `testAtScreenSizes` (it adds the tablet sizes in tablet apps), so overflow shows up per size. A shared widget uses `testWidgetAtSizes` (RTL, 360 and 412 wide, text scale 1.0 and 1.3). |

## How

- Fake the server by overriding providers (`ProviderScope(overrides: [...])`)
  with a fake repository or data source, as the tests under `test/core/` do.
  Never call a real server.
- Find widgets by what the user sees: text from `context.l10n`, semantics,
  icons. A `Key` only when nothing visible identifies it.
- Never call `pumpAndSettle()` without a timeout on a screen that can show a
  looping animation (the skeleton breath, spinners): it never settles. Use
  `pump(const Duration(milliseconds: 100))` instead, or `pumpAndSettle` with a
  short timeout (its third argument, e.g. `const Duration(seconds: 2)`; it
  throws when the screen does not settle in time).
- Run tests with `flutter test --timeout 60s` so a hang fails fast.
- A test never depends on a random mock delay: use fixed or zero delays.
- No `skip:`, no commented-out tests, no golden files of whole screens (screen
  renders go to `build/screens/` through `renderScreen`).
- A test that fails because the code is wrong stays failing: fix the code, or
  report it. Never weaken the test to get green.

## How often to run them

Every run costs a full turn of context, so run few:

- Write one layer (data, then notifiers, then screens), then run that layer's
  tests once. When the feature is done, run the whole feature folder once.
  About 8 `flutter test` runs per feature at most.
- A test fails: fix it and re-run only that test file.
- While building, run `dart analyze` on the folders you changed, once per layer
  and once at the end; the full `flutter analyze` runs once, inside
  `bin/gates.sh`.
