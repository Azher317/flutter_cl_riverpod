---
name: add-feature
description: Scaffold a new feature (domain → data → di → presentation) using the clr-* snippet library. Use when the user asks for a new feature, screen with its own data, or "add an orders feature"; takes the feature name as its argument (/add-feature orders).
argument-hint: <feature-name>
---

# Adding a feature

The feature name is `$ARGUMENTS` (snake_case folder under `lib/features/`).

**Before writing code:**

1. If the feature calls the server, **ask: "Is the backend for this feature
   ready?"** Ready: build against the real API docs in `docs/api/`. Not ready:
   follow "Fake data" in `.claude/rules/data-layer.md` (draft contract first).
2. In the plan, list the shared widgets you will **reuse**, the ones you will
   **improve** (add a parameter), and any **new** one with why none fits
   (`docs/guides/widgets.md`). In tablet apps, say how each screen looks on a
   tablet too.

Ordered checklist. Placeholders are shown against their real `auth` counterparts.
`auth` is the **reference slice**: copy its *shape* — layer order, file naming, the
`Either` contract — never its symbols. No feature imports another; if the new feature
needs the session, watch `currentUserProvider` / `isSignedInProvider` from
`core/session/` and log out via `ref.read(sessionProvider.notifier).logout()`.

| # | Step | File | Rule |
|---|---|---|---|
| 1 | **Entity** | `domain/entities/user_entity.dart` | Plain class. Hand-write `==`/`hashCode`/`toString`. No JSON, no Flutter. |
| 2 | **Repository contract** | `domain/repositories/auth_repository.dart` | `abstract class`; every method returns `Future<Either<Failure, T>>`. |
| 3 | **Params** | `domain/params/login_params.dart` | One plain class per multi-arg usecase. Skip for no-arg calls. |
| 4 | **Usecase** | `domain/usecases/login_usecase.dart` | `implements UseCase<AuthSessionEntity, LoginParams>` (or `NoParamsUseCase<T>`); single `call()` that delegates to the repo. One usecase per operation. |
| 5 | **Models** | `data/models/user_model.dart` | `@freezed abstract class Model with _$Model` (Freezed 3 requires `abstract`/`sealed`) + `@jsonSerializable` (from [annotations/](../../../lib/core/utils/annotations/)); add `const Model._();` so you can define `.toEntity()`. Request-only bodies use `@jsonSerializableRequest`. |
| 6 | **Remote datasource** | `data/datasources/auth_remote_data_source.dart` | `abstract class` + `Impl` taking `ApiConsumer`. Call `_api.post(Endpoints.x, data: ...)`, parse with `Model.fromJson`. **Dio-free.** Add an `on <AppException>` catch *only* when the endpoint reinterprets a status. |
| 7 | **Local datasource** (optional) | `data/datasources/auth_local_data_source.dart` | Secure storage for anything sensitive, `SharedPreferences` otherwise. Wrap failures in `CacheException`. |
| 8 | **Endpoint constant** | [endpoints.dart](../../../lib/core/network/endpoints.dart) | `static const String login = '/auth/login';` — paths live in one place. |
| 9 | **Repository impl** | `data/repositories/auth_repository_impl.dart` | `with SafeRepositoryCall implements AuthRepository`; every method body is `guard(() async {...})`. This is the *only* exception→failure translation. |
| 10 | **DI wiring** | `di/auth_providers.dart` | `@riverpod` functions: datasource → repository → one provider per usecase. `ref.watch(...)` the dependency. |
| 11 | **Notifier** | `presentation/notifiers/login_notifier.dart` | `@riverpod class XNotifier extends _$XNotifier`. A **load** runs in `build()` and throws its Failure (`result.fold((f) => throw f, (v) => v)`) so the app retry policy can retry it. An **action** sets `AsyncLoading`, then `.fold()`s into `AsyncError(failure, StackTrace.current)` / `AsyncData` (never retried), with `if (!ref.mounted) return;` after the await. Both pass `cancelToken: ref.cancelToken()` to the use case, and use case → repository → data source → `ApiConsumer` pass it on. |
| 12 | **Screen** | `presentation/screens/login_screen.dart` | `ConsumerWidget`, or `HookConsumerWidget`/`StatefulHookConsumerWidget` if you need hooks. A **load** is shown only through `AppAsyncView` (`clr-pres-screen`; skeleton from the real widgets fed placeholders, `empty:`, `onRetry:`, `onRefresh:`), never `.when` (`bin/check_arch.sh`). An **action**: `ref.listen` the notifier and call `context.showFailure(failure)` on `AsyncError`. A **form**: wrap the screen (or a form sheet's content) in `UnsavedChangesScope(hasChanges:)` (never a raw `PopScope`, checked); a long form keeps a draft (`useFormDraft` + `FormDraftScope` + `DraftRestoreBanner`, `draft.clear()` when the server accepted it), a short one uses `useFormChanges`; a multi-step form passes `onStepBack` ([widgets.md](../../../docs/guides/widgets.md) "Form with a draft"). |
| 13 | **Route** | [route_names.dart](../../../lib/core/utils/constants/route_names.dart) + [app_router.dart](../../../lib/router/app_router.dart) | Add a `static const` path to `RouteNames`, then a `GoRoute` in `app_router.dart` with `pageBuilder: (context, state) => appPage(context, state, const XScreen())` (`fullscreenDialog: true` for a screen closed with ✕). A row that opens it is an `AppListTile`, or wraps its tap in `PushGuard.run`. |
| 14 | **Strings** | `lib/l10n/arb/app_*.arb` | Use the `add-string` skill: every ARB the app ships. |
| 15 | **Tests** | `test/features/<name>/` | What [testing.md](../../rules/testing.md) "What" lists, layer by layer. Every new screen joins the accessibility sweep (template below).  A bug fixed while building gets a test that fails without the fix (testing.md "Rules for every test"); put its two result lines in the report. |
| 16 | **Verify** | — | Run the `verify` skill (`bin/gates.sh`); stop only when it passes. |
| 17 | **Clean up, report** | — | Stop every background process you started (`flutter run`: send `q` or stop its task; test, gates or log runs still going) and shut down a simulator you booted; never another's. Then report, ending with the output of `bin/session_usage.sh` as it is. |

Provider naming is documented in [feature-layout.md](../../rules/feature-layout.md) — the generator drops a
trailing `Notifier` from a class name.

**What `splash` legitimately skips.** It is presentation-only: no server call, no
persisted state, so there is no entity, contract, usecase, model, datasource,
repository, or `di/` folder to write.
[splash_screen.dart](../../../lib/features/splash/presentation/screens/splash_screen.dart) is an
empty `Scaffold` held while the session restores. Skip steps 1–10 only when
the feature genuinely owns no data. The moment it reads or writes anything remote or
persisted, do the whole chain — don't call a datasource from a notifier.

## Boilerplate

Copy the shape of the matching `auth` file. The `clr-*` snippets in
[.vscode/](../../../.vscode/) (for people in VS Code) produce the same code.

Two gotchas: a request model needs `@freezedRequest` (with a bare `@freezed`,
Freezed only emits `toJson()` when a `fromJson` factory exists, leaving a
send-only body with no serializer), and a new `Failure` kind is a core change:
its exception, mapper branch, `guard()` branch and `localizeFailure()` case
(data-layer.md). Show errors with `context.showFailure`, which already stays
quiet for a cancelled call (`failure.isSilent`).

## Accessibility template (every new screen)

Add the screen to
[test/accessibility/screen_sweep_test.dart](../../../test/accessibility/screen_sweep_test.dart):
a pump function in its data state, with its fakes, then one entry in
`screens`. A main screen (one the app opens on, or a tab) also gets the 3.1
line.

```dart
Future<void> _orders(
  WidgetTester tester, {
  required Locale locale,
  required ThemeMode themeMode,
  required Size size,
  required double textScale,
}) => pumpApp(
  tester,
  const OrdersScreen(),
  locale: locale,
  themeMode: themeMode,
  size: size,
  textScale: textScale,
  overrides: [ordersRepositoryProvider.overrideWithValue(FakeOrdersRepository())],
);

// in main():
//   'orders': _orders,                        → guidelines + text scale 2.0
//   textScaleSweep('orders', _orders, scale: 3.1);   (main screens only)
```

A failure is a bug in the screen: an unlabelled tap target (give the icon
button a `tooltip`, or `MergeSemantics` a checkbox with its row), a target
under 48 × 48, faint text, or a fixed height that clips large text. Fix the
screen; never loosen the sweep.
