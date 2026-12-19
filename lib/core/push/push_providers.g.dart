// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pushMessaging)
final pushMessagingProvider = PushMessagingProvider._();

final class PushMessagingProvider
    extends $FunctionalProvider<PushMessaging, PushMessaging, PushMessaging>
    with $Provider<PushMessaging> {
  PushMessagingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushMessagingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushMessagingHash();

  @$internal
  @override
  $ProviderElement<PushMessaging> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushMessaging create(Ref ref) {
    return pushMessaging(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushMessaging value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushMessaging>(value),
    );
  }
}

String _$pushMessagingHash() => r'6b23dc75eefdd211f71c20728c5c0bfe12077fdb';

@ProviderFor(pushTokenRegistrar)
final pushTokenRegistrarProvider = PushTokenRegistrarProvider._();

final class PushTokenRegistrarProvider
    extends
        $FunctionalProvider<
          PushTokenRegistrar,
          PushTokenRegistrar,
          PushTokenRegistrar
        >
    with $Provider<PushTokenRegistrar> {
  PushTokenRegistrarProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushTokenRegistrarProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushTokenRegistrarHash();

  @$internal
  @override
  $ProviderElement<PushTokenRegistrar> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PushTokenRegistrar create(Ref ref) {
    return pushTokenRegistrar(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushTokenRegistrar value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushTokenRegistrar>(value),
    );
  }
}

String _$pushTokenRegistrarHash() =>
    r'9bc0e80ae032aa125fb59420abc5b43f8e54a5e8';

/// Where a tapped notification wants to go, until the router can take it:
/// it waits while the splash is up and while the user is signed out (then
/// opens after sign-in). `PushHost` opens it and clears it.
// keepAlive: App-lifetime service: push.

@ProviderFor(PendingPushRoute)
final pendingPushRouteProvider = PendingPushRouteProvider._();

/// Where a tapped notification wants to go, until the router can take it:
/// it waits while the splash is up and while the user is signed out (then
/// opens after sign-in). `PushHost` opens it and clears it.
// keepAlive: App-lifetime service: push.
final class PendingPushRouteProvider
    extends $NotifierProvider<PendingPushRoute, String?> {
  /// Where a tapped notification wants to go, until the router can take it:
  /// it waits while the splash is up and while the user is signed out (then
  /// opens after sign-in). `PushHost` opens it and clears it.
  // keepAlive: App-lifetime service: push.
  PendingPushRouteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingPushRouteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingPushRouteHash();

  @$internal
  @override
  PendingPushRoute create() => PendingPushRoute();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$pendingPushRouteHash() => r'eec0bfabd93c1e80a99213f179aea26567aaec47';

/// Where a tapped notification wants to go, until the router can take it:
/// it waits while the splash is up and while the user is signed out (then
/// opens after sign-in). `PushHost` opens it and clears it.
// keepAlive: App-lifetime service: push.

abstract class _$PendingPushRoute extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The routes a notification may open ([RouteNames.pushTargets]); tests
/// pass their own.
// keepAlive: App-lifetime service: push.

@ProviderFor(pushTargets)
final pushTargetsProvider = PushTargetsProvider._();

/// The routes a notification may open ([RouteNames.pushTargets]); tests
/// pass their own.
// keepAlive: App-lifetime service: push.

final class PushTargetsProvider
    extends $FunctionalProvider<Set<String>, Set<String>, Set<String>>
    with $Provider<Set<String>> {
  /// The routes a notification may open ([RouteNames.pushTargets]); tests
  /// pass their own.
  // keepAlive: App-lifetime service: push.
  PushTargetsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushTargetsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushTargetsHash();

  @$internal
  @override
  $ProviderElement<Set<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Set<String> create(Ref ref) {
    return pushTargets(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$pushTargetsHash() => r'ed49771da48b21150befbedb6ec20bd7b2a69986';

/// Pushes that arrived while the app is open, already checked (account,
/// allow-listed route). `PushHost` shows each as an in-app snackbar.
// keepAlive: App-lifetime service: push.

@ProviderFor(foregroundPushes)
final foregroundPushesProvider = ForegroundPushesProvider._();

/// Pushes that arrived while the app is open, already checked (account,
/// allow-listed route). `PushHost` shows each as an in-app snackbar.
// keepAlive: App-lifetime service: push.

final class ForegroundPushesProvider
    extends
        $FunctionalProvider<
          StreamController<PushMessage>,
          StreamController<PushMessage>,
          StreamController<PushMessage>
        >
    with $Provider<StreamController<PushMessage>> {
  /// Pushes that arrived while the app is open, already checked (account,
  /// allow-listed route). `PushHost` shows each as an in-app snackbar.
  // keepAlive: App-lifetime service: push.
  ForegroundPushesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foregroundPushesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foregroundPushesHash();

  @$internal
  @override
  $ProviderElement<StreamController<PushMessage>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StreamController<PushMessage> create(Ref ref) {
    return foregroundPushes(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StreamController<PushMessage> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StreamController<PushMessage>>(
        value,
      ),
    );
  }
}

String _$foregroundPushesHash() => r'561bacd3210418b449868d6cec7cedd704d6b3e6';

/// The push plumbing every app needs, whatever the provider:
///
/// - the device token goes to the backend while signed in (launch, sign-in,
///   token refresh) and is withdrawn right after sign-out;
/// - a tap (app open, in the background, or launched from closed) queues its
///   [PushMessage.route] for `PushHost`, which opens it once the splash is
///   gone and the user is signed in;
/// - a route that is not in [RouteNames.pushTargets] (or not in-app at all)
///   opens Home instead, and is logged;
/// - a push for another account than the signed-in one
///   ([PushMessage.userId]) is dropped, and logged;
/// - a push that arrives while the app is open is passed on, and
///   `PushHost` shows it as an in-app snackbar with "Open"
///   ([foregroundPushesProvider]).
///
/// Started by `PushHost`. With the default [NoPushMessaging] it does
/// nothing.
// keepAlive: App-lifetime service: push.

@ProviderFor(PushController)
final pushControllerProvider = PushControllerProvider._();

/// The push plumbing every app needs, whatever the provider:
///
/// - the device token goes to the backend while signed in (launch, sign-in,
///   token refresh) and is withdrawn right after sign-out;
/// - a tap (app open, in the background, or launched from closed) queues its
///   [PushMessage.route] for `PushHost`, which opens it once the splash is
///   gone and the user is signed in;
/// - a route that is not in [RouteNames.pushTargets] (or not in-app at all)
///   opens Home instead, and is logged;
/// - a push for another account than the signed-in one
///   ([PushMessage.userId]) is dropped, and logged;
/// - a push that arrives while the app is open is passed on, and
///   `PushHost` shows it as an in-app snackbar with "Open"
///   ([foregroundPushesProvider]).
///
/// Started by `PushHost`. With the default [NoPushMessaging] it does
/// nothing.
// keepAlive: App-lifetime service: push.
final class PushControllerProvider
    extends $NotifierProvider<PushController, void> {
  /// The push plumbing every app needs, whatever the provider:
  ///
  /// - the device token goes to the backend while signed in (launch, sign-in,
  ///   token refresh) and is withdrawn right after sign-out;
  /// - a tap (app open, in the background, or launched from closed) queues its
  ///   [PushMessage.route] for `PushHost`, which opens it once the splash is
  ///   gone and the user is signed in;
  /// - a route that is not in [RouteNames.pushTargets] (or not in-app at all)
  ///   opens Home instead, and is logged;
  /// - a push for another account than the signed-in one
  ///   ([PushMessage.userId]) is dropped, and logged;
  /// - a push that arrives while the app is open is passed on, and
  ///   `PushHost` shows it as an in-app snackbar with "Open"
  ///   ([foregroundPushesProvider]).
  ///
  /// Started by `PushHost`. With the default [NoPushMessaging] it does
  /// nothing.
  // keepAlive: App-lifetime service: push.
  PushControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushControllerHash();

  @$internal
  @override
  PushController create() => PushController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$pushControllerHash() => r'650654745e6ca98f23e0fa95fa777f8eec5d7d95';

/// The push plumbing every app needs, whatever the provider:
///
/// - the device token goes to the backend while signed in (launch, sign-in,
///   token refresh) and is withdrawn right after sign-out;
/// - a tap (app open, in the background, or launched from closed) queues its
///   [PushMessage.route] for `PushHost`, which opens it once the splash is
///   gone and the user is signed in;
/// - a route that is not in [RouteNames.pushTargets] (or not in-app at all)
///   opens Home instead, and is logged;
/// - a push for another account than the signed-in one
///   ([PushMessage.userId]) is dropped, and logged;
/// - a push that arrives while the app is open is passed on, and
///   `PushHost` shows it as an in-app snackbar with "Open"
///   ([foregroundPushesProvider]).
///
/// Started by `PushHost`. With the default [NoPushMessaging] it does
/// nothing.
// keepAlive: App-lifetime service: push.

abstract class _$PushController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
