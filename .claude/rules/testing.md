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
`testAtScreenSizes`, `testWidgetAtSizes`, `recordHaptics`, `FakeHttp` and
`fixture()`. Saved server answers live in `test/fixtures/<feature>/`.

## What

| Layer | Test | Don't test |
|---|---|---|
| Data source | Parse a real server answer saved in `test/fixtures/<feature>/` (copied from the server or `docs/api/`), played through `FakeHttp`; one error status. Example: `test/features/auth/data/datasources/auth_remote_data_source_test.dart`. | `ApiConsumer`'s calls on their own: core tests them. |
| Repository | Success (model → entity), and ONE failure proving it goes through `guard()`. | The exception → `Failure` table: core tests it once (`test/core/errors/safe_repository_call_test.dart`). |
| Notifier | Each action: loading, then data or the `Failure`. | — |
| Screen | Loading, error + retry, empty, data, each its own test; the main interaction and what it sends. Once, at the default phone size. | Text copied from the .arb files: find text with `l10n.*`. |
| Layout | One test per screen named "… no overflow": every state at every size (`testAtScreenSizes`) in every shipped language. A shared widget uses `testWidgetAtSizes` (RTL, 360 and 412 wide, text scale 1.0 and 2.0). | Behaviour inside `testAtScreenSizes`. |
| Accessibility | Every screen in [test/accessibility/screen_sweep_test.dart](../../test/accessibility/screen_sweep_test.dart): `guidelineSweep` (Android and iOS tap targets, labelled tap targets, text contrast; ar and en, light and dark) and `textScaleSweep` (text scale 2.0 at every phone size; 3.1, iOS's largest, for the main screens). Helpers: [screen_checks.dart](../../test/helpers/screen_checks.dart). A new shared state widget joins [state_matrix_test.dart](../../test/accessibility/state_matrix_test.dart). | Loosening a guideline: fix the screen. |
| Theme | Screens with their own colours or images: once with `ThemeMode.dark` (`pumpApp(..., themeMode:)`). | — |
| Generated code | Nothing (Freezed, json_serializable, riverpod codegen, the l10n classes). | — |

Rules for every test:

- The file and test name say the rule or bug it protects (`night_shift_test`,
  "a 5xx never shows the server text"), never when it was written (no phase
  or round names). A file of rules starts with a comment stating the rule and
  where it came from.
- The expected value comes from the plan, the design or the API contract,
  never from the code under test. Never copy a table, enum, string or
  constant from `lib/` into a test.
- A test for a bug fix fails before the fix: run it once with the fix taken
  out (`git stash push -- lib/`, run the test, `git stash pop`, run it again)
  and put both result lines in the report.
- A test that fails because the code is wrong stays failing: fix the code or
  report it. Never weaken, skip or delete a test to get green.

## How

- Fake the server by overriding providers (`ProviderScope(overrides: [...])`)
  with a fake repository or data source, never the notifier itself, as the
  tests under `test/core/` do. A data source test answers through `FakeHttp`
  (`test/helpers/fake_http.dart`). A real HTTP request fails the test that
  made it (`test/flutter_test_config.dart`).
- Find widgets by what the user sees: text from `context.l10n`, semantics,
  icons. A `Key` only when nothing visible identifies it.
- Never call `pumpAndSettle()` without a timeout on a screen that can show a
  looping animation (the skeleton breath, spinners): it never settles. Use
  `pump(const Duration(milliseconds: 100))` instead, or `pumpAndSettle` with a
  short timeout (its third argument, e.g. `const Duration(seconds: 2)`; it
  throws when the screen does not settle in time).
- Run tests with `flutter test --timeout 60s` so a hang fails fast.
- A test never depends on a random mock delay: use fixed or zero delays.
- No `skip:` in a test file (the screenshot tag's skip in `dart_test.yaml` is
  the one exception), no commented-out tests, no golden files of whole screens
  (screen renders go to `build/screens/` through `renderScreen`).
  `bin/check_arch.sh` fails on `skip:`, `matchesGoldenFile`, Arabic text in
  `find.text(` under `test/features/`, and a `testAtScreenSizes` whose name
  lacks "overflow".

## How often to run them

Every run costs a full turn of context, so run few:

- Write one layer (data, then notifiers, then screens), then run that layer's
  tests once. When the feature is done, run the whole feature folder once.
  About 8 `flutter test` runs per feature at most.
- A test fails: fix it and re-run only that test file.
- While building, run `dart analyze` on the folders you changed, once per layer
  and once at the end; the full `flutter analyze` runs once, inside
  `bin/gates.sh`.
