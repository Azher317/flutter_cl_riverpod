class RouteNames {
  const RouteNames._();

  static const String splash = '/splash';
  static const String home = '/';
  static const String login = '/login';

  /// Guest-mode apps only: screens a guest is sent to sign in for.
  static const Set<String> signedInOnly = {};

  /// The routes a notification may open, as path patterns: `:name` matches
  /// one segment (`/orders/:id` opens `/orders/42`). Anything else opens
  /// [home] and is logged (`PushController`). Add a route here when the
  /// backend starts sending it.
  static const Set<String> pushTargets = {home};

  // --- The sign-in screen's query: why it opened, where to go after. ---

  /// Query key: the in-app location to return to after signing in, or to
  /// open once the splash is done ([splashFor]).
  static const String fromParam = 'from';

  /// Query key: why the sign-in screen opened ([reasonExpired],
  /// [reasonUnreadable]); the screen says so once.
  static const String reasonParam = 'reason';

  /// The server ended the session (a 401).
  static const String reasonExpired = 'expired';

  /// The stored session couldn't be read (the secure store failed).
  static const String reasonUnreadable = 'unreadable';

  /// The sign-in location with its reason and return location, if any.
  static String loginFor({String? reason, String? from}) {
    final query = {reasonParam: ?reason, fromParam: ?from};
    return Uri(
      path: login,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  /// The splash location keeping [from], the location to open once the
  /// session is restored: a location restored after the OS ended the app, or
  /// a deep link opened at launch.
  static String splashFor({String? from}) => Uri(
    path: splash,
    queryParameters: from == null ? null : {fromParam: from},
  ).toString();

  /// Whether [location] is a place inside this app the router may open: a
  /// path from the root, no scheme, no host (`//evil.com`), and not the
  /// splash or the sign-in screen. Guards `?from=` and notification routes
  /// against external URLs.
  static bool isInAppLocation(String? location) {
    if (location == null || !location.startsWith('/')) return false;
    final uri = Uri.tryParse(location);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return false;
    return uri.path != splash && uri.path != login;
  }

  /// Whether [location] is an in-app location matching one of [targets]
  /// (default [pushTargets]).
  static bool isPushTarget(
    String location, {
    Set<String> targets = pushTargets,
  }) {
    if (!isInAppLocation(location)) return false;
    final path = Uri.parse(location).path;
    final parts = _segments(path);
    return targets.any((pattern) {
      final want = _segments(pattern);
      if (want.length != parts.length) return false;
      for (var i = 0; i < want.length; i++) {
        final w = want[i];
        if (w.startsWith(':') ? parts[i].isEmpty : w != parts[i]) {
          return false;
        }
      }
      return true;
    });
  }

  static List<String> _segments(String path) =>
      path.split('/').where((s) => s.isNotEmpty).toList();
}
