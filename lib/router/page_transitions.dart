import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/branding/splash_host.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The page for every screen route: `GoRoute(pageBuilder: appPage(…))`.
///
/// It moves the way the phone does ([AppPage]): Android's predictive back,
/// the iOS slide with its edge swipe. [fullscreenDialog] (a screen that
/// covers the app to do one job, closed with ✕): a fade instead.
///
/// Named after the route (route logs) and restorable: after Android ends
/// the app in the background, it comes back on this page
/// (`restorationScopeId` on the app and the router).
Page<void> appPage(
  BuildContext context,
  GoRouterState state,
  Widget child, {
  bool fullscreenDialog = false,
}) => AppPage<void>(
  key: state.pageKey,
  // Route logs and the route observer name the screen, not the class.
  name: state.name ?? state.matchedLocation,
  restorationId: state.pageKey.value,
  fullscreenDialog: fullscreenDialog,
  child: child,
);

/// A screen's page. Normal pages play the theme's platform transition
/// (`AppTheme`'s `pageTransitionsTheme`): Android
/// [PredictiveBackPageTransitionsBuilder] (the back gesture previews the
/// screen below), iOS [CupertinoPageTransitionsBuilder] (slide, edge
/// swipe-back that follows the finger). Both read the text direction, so in
/// Arabic and Kurdish a page slides in from the left.
///
/// Our own fade only where the platform has none to give:
/// - the page pushed while the splash is up skips its entrance: the splash
///   fades out over it ([SplashHandoff]);
/// - a [fullscreenDialog] page fades in and out ([Time.page]).
///
/// Reduced motion (Android "Remove animations", iOS Reduce Motion,
/// `ReduceMotionScope`): every push and pop takes zero time, and heroes
/// don't fly.
///
/// The app's bottom sheets lean the page back while open: the page accepts
/// their `delegatedTransition` ([MaterialRouteTransitionMixin]).
class AppPage<T> extends Page<T> {
  const AppPage({
    super.key,
    super.name,
    super.restorationId,
    this.fullscreenDialog = false,
    required this.child,
  });

  final bool fullscreenDialog;
  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _AppPageRoute<T>(this);
}

class _AppPageRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T> {
  _AppPageRoute(AppPage<T> page) : super(settings: page);

  AppPage<T> get _page => settings as AppPage<T>;

  @override
  bool get fullscreenDialog => _page.fullscreenDialog;

  @override
  bool get maintainState => true;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';

  /// Read from the navigator at each push and pop (the mixin sets the
  /// controller's durations then), so toggling the setting takes effect on
  /// the next move.
  bool get _reduceMotion => switch (navigator) {
    final nav? => MediaQuery.maybeDisableAnimationsOf(nav.context) ?? false,
    null => false,
  };

  @override
  Duration get transitionDuration => _reduceMotion
      ? Duration.zero
      : fullscreenDialog
      ? Time.page
      : super.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _reduceMotion
      ? Duration.zero
      : fullscreenDialog
      ? Time.page
      : super.reverseTransitionDuration;

  @override
  Widget buildContent(BuildContext context) =>
      HeroMode(enabled: !context.reduceMotion, child: _page.child);

  /// Pushed while the splash is still up; decided once.
  late final bool _underSplash = switch (navigator) {
    final nav? =>
      SplashHandoff.maybeOf(nav.context, listen: false)?.active ?? false,
    null => false,
  };

  late final CurvedAnimation _fade = CurvedAnimation(
    parent: animation!,
    curve: Motion.standard,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Its entrance only: a later pop still plays. The tree keeps its shape
    // either way, so the page never loses its state.
    final skip = _underSplash && animation.status != AnimationStatus.reverse;
    if (skip) animation = kAlwaysCompleteAnimation;
    if (fullscreenDialog) {
      return FadeTransition(opacity: skip ? animation : _fade, child: child);
    }
    return super.buildTransitions(
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }
}
