# Routes

The one list of the app's routes. Each path is a constant on `RouteNames`
([route_names.dart](../../lib/core/utils/constants/route_names.dart)); the
`GoRoute`s are in [app_router.dart](../../lib/router/app_router.dart). Add a
row whenever a route is added or removed. How routing works:
[.claude/rules/routing.md](../../.claude/rules/routing.md).

| `RouteNames` | Path | Screen | Signed in only |
|---|---|---|---|
| `splash` | `/splash` | `SplashScreen` | no (held while the session restores) |
| `home` | `/` | `HomeScreen` | yes |
| `login` | `/login` | `LoginScreen` | no (signed-out only) |

`RouteNames.signedInOnly` (guest-mode apps): empty.
