// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lifecycle.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [AppLifecycle]. main.dart overrides it with one that follows the
/// platform; tests get one they drive with [AppLifecycle.changed].
// keepAlive: App-lifetime service: the app lifecycle.

@ProviderFor(appLifecycle)
final appLifecycleProvider = AppLifecycleProvider._();

/// The app's [AppLifecycle]. main.dart overrides it with one that follows the
/// platform; tests get one they drive with [AppLifecycle.changed].
// keepAlive: App-lifetime service: the app lifecycle.

final class AppLifecycleProvider
    extends $FunctionalProvider<AppLifecycle, AppLifecycle, AppLifecycle>
    with $Provider<AppLifecycle> {
  /// The app's [AppLifecycle]. main.dart overrides it with one that follows the
  /// platform; tests get one they drive with [AppLifecycle.changed].
  // keepAlive: App-lifetime service: the app lifecycle.
  AppLifecycleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLifecycleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLifecycleHash();

  @$internal
  @override
  $ProviderElement<AppLifecycle> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppLifecycle create(Ref ref) {
    return appLifecycle(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLifecycle value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLifecycle>(value),
    );
  }
}

String _$appLifecycleHash() => r'67c5b2a4df61ca11a6308b78513dd38cc93ca48a';
