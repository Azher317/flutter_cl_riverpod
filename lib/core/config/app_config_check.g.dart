// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_config_check.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appConfigCheck)
final appConfigCheckProvider = AppConfigCheckProvider._();

final class AppConfigCheckProvider
    extends $FunctionalProvider<AppConfigCheck, AppConfigCheck, AppConfigCheck>
    with $Provider<AppConfigCheck> {
  AppConfigCheckProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appConfigCheckProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appConfigCheckHash();

  @$internal
  @override
  $ProviderElement<AppConfigCheck> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppConfigCheck create(Ref ref) {
    return appConfigCheck(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppConfigCheck value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppConfigCheck>(value),
    );
  }
}

String _$appConfigCheckHash() => r'eea6df7ecb58839e4b2403060ee63a86f88badfc';
