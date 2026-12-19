import 'dart:async';

import 'package:app/core/config/app_config.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/push/push_messaging.dart';
import 'package:app/core/push/push_providers.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Starts the push plumbing ([PushController]) and hands a tapped
/// notification's route to the router, which `core/` can't import: [open]
/// is given by app.dart. Never asks for the notification permission.
///
/// - A tap waits while the splash is up. Signed out, it follows the app's
///   sign-in [mode] (docs/guides/push.md, "Taps while signed out"):
///   - `none`: opens at once;
///   - `required`: kept; the redirect shows sign-in; opens after sign-in;
///   - `guest`: opens at once, unless its path is in [signedInOnly] or the
///     push names a user: then kept, sign-in opened here once, opened after
///     sign-in.
/// - A push that names a user opens only for that user (checked again after
///   sign-in, `PendingPushRoute.take`).
/// - A push that arrives while the app is open shows as the app's own
///   snackbar ([AppMessenger]) with "Open" when it has a route, never as a
///   system banner (the adapter's part, push_messaging.dart).
class PushHost extends ConsumerStatefulWidget {
  const PushHost({
    super.key,
    required this.routeChanges,
    required this.location,
    required this.open,
    this.mode = AppConfig.signIn,
    this.signedInOnly = RouteNames.signedInOnly,
    required this.child,
  });

  final Listenable routeChanges;
  final String Function() location;
  final void Function(String route) open;

  /// The app's sign-in mode ([AppConfig.signIn]); tests pass their own.
  final SignInMode mode;

  /// Guest apps: the screens a guest is sent to sign in for, as path
  /// patterns ([RouteNames.signedInOnly]); tests pass their own.
  final Set<String> signedInOnly;
  final Widget child;

  @override
  ConsumerState<PushHost> createState() => _PushHostState();
}

class _PushHostState extends ConsumerState<PushHost> {
  StreamSubscription<PushMessage>? _foreground;

  /// A guest app opened sign-in for the queued route already.
  bool _askedToSignIn = false;

  @override
  void initState() {
    super.initState();
    widget.routeChanges.addListener(_flush);
    ref
      ..listenManual(pendingPushRouteProvider, (_, _) => _flush())
      ..listenManual(isSignedInProvider, (_, _) => _flush());
    _foreground = ref.read(foregroundPushesProvider).stream.listen(_show);
  }

  @override
  void dispose() {
    widget.routeChanges.removeListener(_flush);
    unawaited(_foreground?.cancel());
    super.dispose();
  }

  void _flush() {
    final here = widget.location();
    if (here == RouteNames.splash) return;
    if (ref.read(pendingPushRouteProvider) == null) return;
    final signedIn = ref.read(isSignedInProvider);
    if (!signedIn && widget.mode != SignInMode.none && _needsSignIn()) {
      // Keep it for after sign-in. A guest app shows sign-in once; a
      // sign-in-required app is already there.
      if (widget.mode == SignInMode.guest &&
          !_askedToSignIn &&
          here != RouteNames.login) {
        _askedToSignIn = true;
        widget.open(RouteNames.login);
      }
      return;
    }
    _askedToSignIn = false;
    final route = ref.read(pendingPushRouteProvider.notifier).take();
    if (route != null) widget.open(route);
  }

  /// Signed out: whether the queued push must wait for a sign-in. A
  /// sign-in-required app always waits; a guest app only for a screen that
  /// needs an account or a push for one user.
  bool _needsSignIn() {
    if (widget.mode != SignInMode.guest) return true;
    final pending = ref.read(pendingPushRouteProvider.notifier);
    if (pending.isPersonal()) return true;
    final route = ref.read(pendingPushRouteProvider)!;
    return RouteNames.isPushTarget(route, targets: widget.signedInOnly);
  }

  void _show(PushMessage message) {
    final text = [
      message.title,
      message.body,
    ].where((t) => t.trim().isNotEmpty).join('\n');
    final route = message.route;
    final l10n = AppMessenger.key.currentContext?.l10n ?? context.l10n;
    AppMessenger.show(
      text,
      action: route == null
          ? null
          : SnackBarAction(
              label: l10n.pushOpen,
              onPressed: () => ref
                  .read(pendingPushRouteProvider.notifier)
                  .open(route, forUser: message.userId),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(pushControllerProvider);
    return widget.child;
  }
}
