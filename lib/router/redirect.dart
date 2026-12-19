import 'package:app/core/config/app_config.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/session/sign_in_gate.dart'; // new_app:guest
import 'package:app/core/utils/constants/route_names.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Where the router sends the user, or `null` to stay. Pure, so it is
/// tested on its own (test/router/redirect_test.dart).
///
/// [start] (debug builds only, see `debugStartRoute`) replaces the home route
/// as the place the splash and a fresh sign-in lead to. [signedInOnly] is
/// [RouteNames.signedInOnly]; tests pass their own.
///
/// Session end and return:
/// - [signedOutBy] `expired` (a 401): sign-in opens with
///   `reason=expired&from=<where the user was>` ([here], the full location).
///   A manual sign-out adds neither.
/// - [unreadable]: the stored session couldn't be read (state unknown);
///   sign-in opens with `reason=unreadable`.
/// - Signed in on the sign-in screen: back to [from] (its `from` query) when
///   it is an in-app location ([RouteNames.isInAppLocation]), else home.
///
/// Restored and deep-linked locations: while the session restores, any
/// in-app location other than home waits on the splash as its `from`
/// ([RouteNames.splashFor]); the splash then opens it (or sign-in for it,
/// when it needs an account), so Android process death and a launch link
/// land where they pointed.
String? appRedirect({
  required String location,
  required bool restoring,
  required bool signedIn,
  bool handBack = false,
  String? start,
  SignInMode mode = AppConfig.signIn,
  Set<String> signedInOnly = RouteNames.signedInOnly,
  String? here,
  String? from,
  SignOutReason? signedOutBy,
  bool unreadable = false,
}) {
  // Session still restoring from cache: hold on the splash screen.
  if (restoring) {
    if (location == RouteNames.splash) return null;
    final keep = here ?? location;
    return location != RouteNames.home && RouteNames.isInAppLocation(keep)
        ? RouteNames.splashFor(from: keep)
        : RouteNames.splash;
  }

  final home = start ?? RouteNames.home;
  // Leaving the splash: the location it kept, if any.
  final kept = location == RouteNames.splash && RouteNames.isInAppLocation(from)
      ? from
      : null;

  if (!signedIn) {
    // No sign-in at all: everyone uses the app as is.
    if (mode == SignInMode.none) {
      return location == RouteNames.splash ? kept ?? home : null;
    }
    if (location == RouteNames.login) return null;
    final expired = signedOutBy == SignOutReason.expired;
    final returnTo = expired && RouteNames.isInAppLocation(here ?? location)
        ? here ?? location
        : null;
    final toLogin = RouteNames.loginFor(
      reason: unreadable
          ? RouteNames.reasonUnreadable
          : expired
          ? RouteNames.reasonExpired
          : null,
      from: returnTo ?? kept,
    );
    if (mode == SignInMode.required) return toLogin;
    // Guest mode: browse freely, except screens that need an account.
    if (location == RouteNames.splash) {
      if (kept == null) return home;
      return signedInOnly.contains(Uri.parse(kept).path) ? toLogin : kept;
    }
    if (signedInOnly.contains(location)) return toLogin;
    return null;
  }

  // Signed in. A sign-in opened by requireSignIn is closed by the router's
  // hand-back listener (back to the screen that asked), so stay put.
  if (location == RouteNames.login) {
    if (handBack) return null;
    return RouteNames.isInAppLocation(from) ? from : home;
  }
  if (location == RouteNames.splash) return kept ?? home;
  return null;
}

/// [appRedirect] fed from the app's state: the router's `redirect`.
String? routerRedirect(Ref ref, GoRouterState state, {String? start}) {
  final session = ref.read(sessionProvider);
  return appRedirect(
    location: state.matchedLocation,
    here: state.uri.toString(),
    from: state.uri.queryParameters[RouteNames.fromParam],
    restoring: session.isLoading,
    signedIn: session.value != null,
    unreadable: session.hasError && !session.hasValue,
    signedOutBy: ref.read(lastSignOutProvider),
    handBack: ref.read(signInHandBackProvider), // new_app:guest
    start: start,
  );
}

// new_app:guest-start
/// Sign-in hand-back (guest mode): once a sign-in opened by
/// `requireSignIn` succeeds, close it, so the screen that asked is back on
/// top and finishes its action.
void listenForSignInHandBack(Ref ref, GoRouter router) {
  ref.listen(isSignedInProvider, (_, signedIn) {
    if (signedIn && ref.read(signInHandBackProvider) && router.canPop()) {
      router.pop();
    }
  });
}

// new_app:guest-end
