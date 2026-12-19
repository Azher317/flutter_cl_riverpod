# Routes

The one list of the app's routes. Each path is a constant on `RouteNames`
([route_names.dart](../../lib/core/utils/constants/route_names.dart)); the
`GoRoute`s are in [app_router.dart](../../lib/router/app_router.dart). Add a
row whenever a route is added or removed. How routing works:
[.claude/rules/routing.md](../../.claude/rules/routing.md).

| `RouteNames` | Path | Screen | Signed in only |
|---|---|---|---|
| `splash` | `/splash` | `SplashScreen` | no (held while the session restores). Query: `from` (a restored or launch-link location to open next), set only by the redirect |
| `home` | `/` | `HomeScreen` | yes |
| `login` | `/login` | `LoginScreen` | no (signed-out only). Query: `reason` (`expired`, `unreadable`) and `from` (where to return after a 401), set only by the redirect |

`RouteNames.signedInOnly` (guest-mode apps): empty.

`RouteNames.pushTargets` (routes a notification may open; `:name` matches one
segment): `/`. Add a pattern here when the backend starts sending a route.

A location no route matches opens the not-found page
([not_found_page.dart](../../lib/router/not_found_page.dart)): the app's empty state
with "Go home".
