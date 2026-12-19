---
paths:
  - "lib/router/**"
---

# Routing

Single `routerProvider` (`go_router`) in [app_router.dart](../../lib/router/app_router.dart).
Redirects are driven by the core `sessionProvider`'s `AsyncValue`: `isLoading` → hold on
splash; `value == null` → force login; signed in → bounce off splash/login.
`RouterRefreshNotifier` ([router_refresh_notifier.dart](../../lib/router/router_refresh_notifier.dart))
re-runs redirects when session state changes. Paths are constants on `RouteNames`
([route_names.dart](../../lib/core/utils/constants/route_names.dart)) — deliberately in
`core/`, not `router/`, so `core/` widgets can name a route without importing the route
table (CLAUDE.md rule 2). The one list of routes is [docs/guides/routing.md](../../docs/guides/routing.md).

Open screens with go_router (`context.push` / `context.go` with `RouteNames`), never `Navigator.push`/`pushNamed` in lib/features or lib/shared (enforced by bin/check_arch.sh); `Navigator.pop` to close a sheet is fine.

Navigation after login is **declarative** — `LoginNotifier` updates the session and
the redirect does the rest. Don't push routes imperatively on auth state change.

**Sign-in's query** (`RouteNames.loginFor`, built only by the redirect):
`reason=expired` after a 401 (`lastSignOutProvider`), `reason=unreadable` when
the stored session couldn't be read; `LoginScreen(reason:)` says it once in a
snackbar. `from=<location>` is added only after a 401: once signed in, the
redirect returns there if `RouteNames.isInAppLocation(from)` (starts with `/`,
no scheme, no host, not splash or sign-in), else Home. A manual sign-out adds
neither. The router's `redirect` is `routerRedirect(ref, state)`
([redirect.dart](../../lib/router/redirect.dart)).

## Page transitions

Every route uses `pageBuilder: (context, state) => appPage(context, state, const XScreen())`
([page_transitions.dart](../../lib/router/page_transitions.dart); `bin/check_arch.sh`
blocks a GoRoute `builder:` and a raw `MaterialPage`/`CupertinoPage` in lib/router).
Pages move the way the phone does, from `AppTheme`'s `pageTransitionsTheme`: Android
predictive back (`android:enableOnBackInvokedCallback="true"` in the manifest), iOS
slide with edge swipe-back; both slide from the reading side in RTL. Reduced motion:
zero time. Our own fade only for the page pushed under the splash (no entrance) and
`appPage(..., fullscreenDialog: true)` (a screen closed with ✕). Bottom-sheet lean-back
works on these pages. Every page has a restoration id, and the app and router have
`restorationScopeId`s: after Android process death the app reopens on the same location
(the redirect keeps it through the splash as `/splash?from=`, `RouteNames.splashFor`).

**Back never loses work:** a form with changes wraps its screen in
`UnsavedChangesScope` (never a raw `PopScope` in features, checked); app-bar back
buttons call `Navigator.maybePop` (never `context.pop()`, which skips it).

**One push per tap:** `AppListTile` guards its tap ([PushGuard](../../lib/core/widgets/push_guard.dart));
any other tappable that opens a screen wraps its handler in `PushGuard.run(context, ...)`.

## Splash

`SplashHost` (app.dart builder) draws the splash over the app until the router leaves
`RouteNames.splash`, then fades out over the first screen. The splash route itself is
an empty `Scaffold`. Leaving splash is driven by the session (never a timer). Native splash
colours in `pubspec.yaml` must equal the theme's `surface`; rerun
`dart run flutter_native_splash:create` after changing them or the logo.

## Bottom navigation (opt-in)

Only for apps whose design has a bottom navigation bar. Replace the tab routes with a
`StatefulShellRoute` built by [AppShell](../../lib/router/app_shell.dart); each branch keeps
its own history. Back closes a tab's own pages, then goes to the home tab
(`homeIndex`, 0), then leaves the app; re-tapping the current tab pops it to its root. Pushed detail pages that should cover the bar use
`parentNavigatorKey: _rootNavigatorKey`.

```dart
StatefulShellRoute(
  pageBuilder: (context, state, shell) => appPage(context, state, shell),
  builder: (context, state, shell) => shell,
  navigatorContainerBuilder: (context, shell, children) => AppShell(
    shell: shell,
    children: children,
    destinations: [
      NavigationDestination(icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home), label: context.l10n.home),
      NavigationDestination(icon: const Icon(Icons.person_outline),
          selectedIcon: const Icon(Icons.person), label: context.l10n.account),
    ],
  ),
  branches: [
    StatefulShellBranch(routes: [
      GoRoute(path: RouteNames.home,
          pageBuilder: (context, state) => appPage(context, state, const HomeScreen())),
    ]),
    StatefulShellBranch(routes: [
      GoRoute(path: RouteNames.account,
          pageBuilder: (context, state) => appPage(context, state, const AccountScreen())),
    ]),
  ],
),
```

An app without bottom navigation deletes `lib/router/app_shell.dart`.

## Adding a route

1. Add the path constant to `RouteNames`.
2. Add the `GoRoute` with `pageBuilder: (context, state) => appPage(context, state, const XScreen())`
   (or under the shell branch it belongs to). Only `lib/router/` imports the screen.
3. A screen only for signed-in users in a guest-mode app: add its path to
   `RouteNames.signedInOnly`. Never a guard widget.
4. Navigate with `context.go` / `context.push` for normal moves; never after
   sign-in or sign-out (rule 15).
5. Add its row to [docs/guides/routing.md](../../docs/guides/routing.md) (build-phase
   opens screens from that list with `INITIAL_ROUTE`).
