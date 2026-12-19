---
paths:
  - "lib/core/session/**"
  - "lib/core/network/**"
  - "lib/main.dart"
---

# Session & networking

**Session is a core concern, not a feature.** `core/session/` owns the whole thing:
the state notifier `Session`
([session_notifier.dart](../../lib/core/session/session_notifier.dart), provider
`sessionProvider`, holding `AsyncValue<AuthSessionEntity?>`), the persistence
(`SessionRepository` over secure storage —
[session_repository.dart](../../lib/core/session/data/session_repository.dart)), and the
entities ([auth_session_entity.dart](../../lib/core/session/entities/auth_session_entity.dart),
[user_entity.dart](../../lib/core/session/entities/user_entity.dart)). No override, no
throwing session provider — it's self-contained core.

**Access is split so the token never leaks to features:**

- **Features read** the session through `currentUserProvider` (`UserEntity?`) and
  `isSignedInProvider` (`bool`), both in
  [session_notifier.dart](../../lib/core/session/session_notifier.dart). **No token.**
  These are the only session reads presentation ever makes.
- **Features write** only through `ref.read(sessionProvider.notifier)` —
  `setSession(...)` after login, `logout()`. Only `core/network` calls
  `expire()`. Never `ref.watch`/`ref.read` of
  `sessionProvider` itself.
- **The network layer** reads the token straight from `sessionProvider`'s `AsyncValue`
  (`ref.read(sessionProvider).value?.token`) inside the Dio `Authenticator`
  ([authenticator.dart](../../lib/core/network/authenticator.dart)). `core/network` and
  `lib/router` (redirects) are the only readers of `sessionProvider`'s state.

Both read providers are `keepAlive` and derive from `sessionProvider` with `select`, so
they rebuild exactly when the user or signed-in flag changes — on login, logout and
cache restore. `isSignedInProvider` is `false` while the session restores; the router
watches `sessionProvider`'s raw `AsyncValue` for `isLoading` and holds on splash, so
screens never see that state. Any user-scoped provider watches `currentUserProvider`
(or is autoDispose) so it rebuilds/clears when the session drops to `null` — `logout()`
can't invalidate feature providers itself without `core/` importing features.

**Restore at launch** (`Session.build`): capped at 3 s. Past it the app opens
signed out only when no session is stored (`SessionRepository.hasStoredSession`,
a plain prefs marker kept with the session, no token); with one stored it
waits for it (up to 10 s) and opens signed in. A secure-store **read error is
not "no session"** ([native-bridges.md](native-bridges.md)): `read()` throws
`SessionReadException(code)`, `Session` logs it and reads once more after
300 ms; a second error leaves the state **unknown** (`AsyncError`, never
`null`), keeps the stored session on disk, sends the user to sign-in with
"couldn't read your saved sign-in", and reads again quietly each time the app
comes back to the foreground.

**How a session ends:**
- `logout({keepDrafts = false})`: the user signed out. Sign-in shows, then
  Home. Drafts are cleared unless `keepDrafts`.
- `expire()`: the server refused the session (a 401 on a signed-in call,
  [session_expiry.dart](../../lib/core/network/session_expiry.dart), once
  for any number of failing calls; never the login call, which passes
  `skipAuthLogout`). Drafts are **kept**; sign-in says the session expired
  and, after signing in, the router returns to the screen the user was on
  (`/login?reason=expired&from=…`, routing.md). No refresh token: our
  backends have none.
- Both delete the user's read cache. `lastSignOutProvider` holds why the
  last session ended (`SignOutReason`) until the next sign-in; only the
  router reads it.
- **Drafts:** whatever keeps unsent drafts implements `SignOutDrafts`
  ([sign_out_drafts.dart](../../lib/core/session/sign_out_drafts.dart)) and
  overrides `signOutDraftsProvider`; the structure ships a no-op. A 401 never
  calls it.

**Coming back to the app** ([core/lifecycle/](../../lib/core/lifecycle/)):
`AppLifecycle` is the app's one `AppLifecycleListener` (checked; main.dart
creates it). After 5+ minutes in the background: loads that opted in reload
when stale (`ref.refreshWhenStale()`, data-layer.md), permission states are
read again (`permissionStatusProvider`), and the app config is checked
(`AppConfigCheck`, a no-op until the app adds one). Reachability probes only
while it says the app is in the foreground.

**A feature that authenticates produces a session and hands it over** — it does not own
session state. `auth`'s `LoginNotifier` calls `loginUseCase`, then
`ref.read(sessionProvider.notifier).setSession(entity)`. That's the only write path
besides `logout()`. Everything else is read-only through the two derived providers above.

**One provider throws until overridden — `sharedPreferencesProvider`.** Any test
touching `dioProvider`, `settingsProvider`, or anything downstream must supply that
override; the session providers don't need one (they resolve from core). Tests override
`sessionRepositoryProvider` with an in-memory fake to control the cached session.

**`@riverpod` is auto-dispose by default (Riverpod 3).** A plain `@riverpod` provider
resets its state the moment nothing listens — e.g. after you navigate off the screen
that was watching it. A provider whose state must outlive its last listener — session,
dio, storage, settings, any app-lifetime cache — needs `@Riverpod(keepAlive: true)`
(the reason `core/session/`, `dio_module`, both storages and settings all use it).
Feature notifiers and per-screen providers stay plain `@riverpod` unless their state
must survive navigation.

**`keepAlive` is the exception, not the default.** Allowed only for:
- app-lifetime services: Dio, storage, settings, session, push, the router;
- small caches the whole app reads and that are expensive to refetch (store config,
  lookups such as governorates), and only when they watch `currentUserProvider` if
  they are user-scoped, so logout clears them.

Never for screen data (lists, details, forms): those auto-dispose, and Riverpod refetches
them when the screen opens again. A kept-alive provider is never freed for the whole
process. If a screen must survive a short trip away, use `ref.keepAlive()` with a timer
inside the provider, not the annotation. Each `keepAlive: true` carries a one-line
comment saying which case above it is.

Dio is configured in [dio_module.dart](../../lib/core/network/dio_module.dart): base URL
from `ApiDocument`, a `LanguageHeader` interceptor
([language_header.dart](../../lib/core/network/language_header.dart)) sending
`Accept-Language` (the language the app shows, read per request, so a switch applies
at once; the tag comes from `ApiEnvelope.languageTag`), an `Authenticator` interceptor
attaching the bearer token, and `SessionExpiry`
([session_expiry.dart](../../lib/core/network/session_expiry.dart)): a 401 on a
signed-in call triggers **exactly one** `Session.expire()` across concurrent
requests (guarded by a `Completer`). Not a refresh-token flow — a 401 ends the
session, keeping drafts and the screen to return to.
Error kinds and what users see: [data-layer.md](data-layer.md) "Error handling".

**Timeouts** ([network_timeouts.dart](../../lib/core/network/network_timeouts.dart), set by
`appDioOptions`): connect 15 s, send 30 s, receive 30 s. An upload (multipart
`FormData`) passes `extra: NetworkTimeouts.upload()` and gets 120 s to send.

**Cancel when the screen is gone.** Every `ApiConsumer` verb takes an optional
`cancelToken` (a pure-Dart `Cancellation`, core/usecase/, so use cases and
repositories can pass it on). A provider gets one in one line, `ref.cancelToken()`
([ref_cancel.dart](../../lib/core/network/ref_cancel.dart)): it is cancelled in
`ref.onDispose`, so leaving the screen or a rebuild (a watched value changed) stops
the request. It ends as the silent `CancelledFailure`: no error, no snackbar, no
error-level log. Paged lists get theirs from the paging hook.
Debug and UAT builds add `NetworkLogger`
([network_logger.dart](../../lib/core/network/network_logger.dart)): one console line per
call, bodies masked by [redact.dart](../../lib/core/network/redact.dart).

HTTP goes through the manual `ApiConsumer`/`DioConsumer` — **not** Retrofit. Data
sources call `_api.get/post/put/delete` and parse models themselves. Opt a call out
of the 401→logout with `extra: const {'skipAuthLogout': true}` (the login call).
Inject `apiConsumerProvider`; reach raw Dio via `ref.dio` only if you must.

## Offline

The app knows when it can't reach its server, says so calmly, refuses writes,
and shows the last good data for reads. No offline writing, no sync queue.

- **Reachability** ([reachability.dart](../../lib/core/network/reachability.dart)),
  no connectivity package: `DioConsumer` reports each request, a connection
  error means offline and any answer (even a 4xx) means online. A change shows
  only after it held 1.5 s. While offline and in the foreground, a HEAD to the
  API host every 10 s; never while online, never in the background. Only
  `core/network` reports (checked). Read it with `isOfflineProvider`, or
  `connectionProvider` (`online | noInternet | serverDown`).
- **Check now:** `Reachability.recheck()` probes once, right away (3 s at
  most; one probe in flight, shared by every caller). A server that answers
  turns the app online at once, no 1.5 s settle. Used by writes and Retry.
- **Server down or no internet:** after each failed probe, one light check
  of a public host (`connectivitycheck.gstatic.com/generate_204`, 3 s, only
  while offline and in the foreground). It answers → only our server is
  down: the banner reads "Can't reach the server" and a `NetworkFailure`
  carries `serverDown` ("can't reach the server, try later"). It fails too →
  "No internet connection".
- **Banner:** `OfflineBanner`, once in `lib/app.dart` (widgets.md). Screens
  add nothing.
- **Writes** (POST, PUT, PATCH, DELETE) while offline: `DioConsumer` first
  runs `recheck()`; sent if the server answered, otherwise refused before
  sending: `NetworkException`, then `NetworkFailure` and the no-connection
  message. Nothing is queued; a write is never retried by itself.
- **Retry:** while offline a `NetworkFailure` is not retried (main.dart
  passes `reachability.isOffline` to `appRetry`). Tapping Retry on a
  no-connection error (`DefaultErrorWidget`, a paged list's next page)
  rechecks first (`OfflineBanner.recheck`). When the connection is back,
  `AppAsyncView`/`AppPagedList` reload what failed for it.
- **Reads** keep their last good answer only where a repository opts in
  (`cachedRead`, [data-layer.md](data-layer.md) "Last good answer").
- **Simulator:** `--dart-define=SIMULATE_OFFLINE=true` with env/fake.json
  starts the app offline (debug only; docs/guides/building.md).

[api_document.dart](../../lib/core/network/api_document.dart) has no default server:
each run and build names one with `--dart-define-from-file=env/<dev|uat|prod>.json`,
and `ApiDocument.assertConfigured` stops the app at launch when none is named, the
host is still a placeholder, or it ends with `/`. Fill `env/*.json` first in a new
project.

## Push notifications

Push is plumbing in `core/push/` with no provider inside; an app plugs FCM or OneSignal
in through one adapter and one registrar ([docs/guides/push.md](../../docs/guides/push.md)). The token
follows the session (`PushController` watches `isSignedInProvider`), and taps open
through the router via `PushHost`: signed out, by sign-in mode (none: at once;
required: after sign-in; guest: at once unless the route is in
`RouteNames.signedInOnly` or the push names a user, then after sign-in; table in
push.md), only to a route in `RouteNames.pushTargets` (anything else opens
Home, logged), and never for another account (`PushMessage.userId` ≠ the signed-in
user: dropped, logged). A push that arrives while the app is open shows as the app's
snackbar with "Open", never a system banner. Never import a push package outside the
adapter, and never ask for the notification permission on launch.
