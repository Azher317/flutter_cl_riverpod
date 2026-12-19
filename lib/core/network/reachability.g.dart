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

String _$reachabilityHash() => r'1997a47be092bb895006b3adc14f3a54ae07cb73';

/// Whether the server is unreachable (settled), for the widgets that show it.
// keepAlive: App-lifetime service: the connection state.

@ProviderFor(IsOffline)
final isOfflineProvider = IsOfflineProvider._();

/// Whether the server is unreachable (settled), for the widgets that show it.
// keepAlive: App-lifetime service: the connection state.
final class IsOfflineProvider extends $NotifierProvider<IsOffline, bool> {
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
  IsOffline create() => IsOffline();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isOfflineHash() => r'90d7674550867d7694cf1870c2f169770fd82582';

/// Whether the server is unreachable (settled), for the widgets that show it.
// keepAlive: App-lifetime service: the connection state.

abstract class _$IsOffline extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
