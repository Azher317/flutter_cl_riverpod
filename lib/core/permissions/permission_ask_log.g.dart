// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_ask_log.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(permissionAskLog)
final permissionAskLogProvider = PermissionAskLogProvider._();

final class PermissionAskLogProvider
    extends
        $FunctionalProvider<
          PermissionAskLog,
          PermissionAskLog,
          PermissionAskLog
        >
    with $Provider<PermissionAskLog> {
  PermissionAskLogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionAskLogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionAskLogHash();

  @$internal
  @override
  $ProviderElement<PermissionAskLog> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PermissionAskLog create(Ref ref) {
    return permissionAskLog(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionAskLog value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionAskLog>(value),
    );
  }
}

String _$permissionAskLogHash() => r'f8842a78b520c9b1d4ca191a92f91ac343aa7874';
