import 'package:app/core/config/debug_tools.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/features/auth/presentation/screens/login_screen.dart'; // new_app:sign-in
import 'package:app/features/home/presentation/screens/home_screen.dart';
import 'package:app/features/splash/presentation/screens/splash_screen.dart';
import 'package:app/router/not_found_page.dart';
import 'package:app/router/page_transitions.dart';
import 'package:app/router/redirect.dart';
import 'package:app/router/route_log_observer.dart';
import 'package:app/router/router_refresh_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
// GoRouter configuration
// lib/router/app_router.dart

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier(ref);

  final router = GoRouter(
    initialLocation: RouteNames.splash,
    navigatorKey: _rootNavigatorKey,
    // With the app's restorationScopeId (app.dart): after Android ends the
    // app in the background, it reopens on the same pages.
    restorationScopeId: 'router',
    refreshListenable: refreshNotifier,
    observers: [if (showDebugTools) RouteLogObserver()],
    errorPageBuilder: notFoundPage,
    redirect: (context, state) =>
        routerRedirect(ref, state, start: debugStartRoute),
    routes: [
      GoRoute(
        path: RouteNames.splash,
        pageBuilder: (context, state) =>
            appPage(context, state, const SplashScreen()),
      ),
      GoRoute(
        path: RouteNames.home,
        pageBuilder: (context, state) =>
            appPage(context, state, const HomeScreen()),
      ),
      // new_app:sign-in-start
      GoRoute(
        path: RouteNames.login,
        pageBuilder: (context, state) => appPage(
          context,
          state,
          LoginScreen(
            reason: state.uri.queryParameters[RouteNames.reasonParam],
          ),
        ),
      ),
      // new_app:sign-in-end
    ],
  );

  listenForSignInHandBack(ref, router); // new_app:guest

  // Clean up when provider disposes
  ref.onDispose(refreshNotifier.dispose);
  ref.onDispose(router.dispose);

  return router;
});
