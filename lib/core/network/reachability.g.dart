// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reachability.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [Reachability]. main.dart overrides it with the one its retry
/// policy reads; tests get their own (online, never probing unless they make
/// it go offline).
// keepAlive: App-lifetime service: the connection state.

@ProviderFor(reachability)
final reachabilityProvider = ReachabilityProvider._();

/// The app's [Reachability]. main.dart overrides it with the one its retry
/// policy reads; tests get their own (online, never probing unless they make
/// it go offline).
// keepAlive: App-lifetime service: the connection state.

final class ReachabilityProvider
    extends $FunctionalProvider<Reachability, Reachability, Reachability>
    with $Provider<Reachability> {
  /// The app's [Reachability]. main.dart overrides it with the one its retry
  /// policy reads; tests get their own (online, never probing unless they make
  /// it go offline).
  // keepAlive: App-lifetime service: the connection state.
  ReachabilityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reachabilityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reachabilityHash();

  @$internal
  @override
  $ProviderElement<Reachability> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Reachability create(Ref ref) {
    return reachability(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Reachability value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Reachability>(value),
    );
  }
}

String _$reachabilityHash() => r'da622dd3a8a7d1a6502c98e6d7cd2b51fd006fee';

/// The settled [ConnectionStatus].
// keepAlive: App-lifetime service: the connection state.

@ProviderFor(Connection)
final connectionProvider = ConnectionProvider._();

/// The settled [ConnectionStatus].
// keepAlive: App-lifetime service: the connection state.
final class ConnectionProvider
    extends $NotifierProvider<Connection, ConnectionStatus> {
  /// The settled [ConnectionStatus].
  // keepAlive: App-lifetime service: the connection state.
  ConnectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'connectionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$connectionHash();

  @$internal
  @override
  Connection create() => Connection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ConnectionStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ConnectionStatus>(value),
    );
  }
}

String _$connectionHash() => r'f9c5a1e7f7ff01c378be6ae3edc7b622e593b394';

/// The settled [ConnectionStatus].
// keepAlive: App-lifetime service: the connection state.

abstract class _$Connection extends $Notifier<ConnectionStatus> {
  ConnectionStatus build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ConnectionStatus, ConnectionStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ConnectionStatus, ConnectionStatus>,
              ConnectionStatus,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the server is unreachable (settled), for the widgets that show it.
// keepAlive: App-lifetime service: the connection state.

@ProviderFor(isOffline)
final isOfflineProvider = IsOfflineProvider._();

/// Whether the server is unreachable (settled), for the widgets that show it.
// keepAlive: App-lifetime service: the connection state.

final class IsOfflineProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the server is unreachable (settled), for the widgets that show it.
  // keepAlive: App-lifetime service: the connection state.
  IsOfflineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isOfflineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isOfflineHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isOffline(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isOfflineHash() => r'9d1f3848e8f9acb17ffe23fde0e1b08b0e91672e';
