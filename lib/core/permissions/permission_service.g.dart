// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(permissionService)
final permissionServiceProvider = PermissionServiceProvider._();

final class PermissionServiceProvider
    extends
        $FunctionalProvider<
          PermissionService,
          PermissionService,
          PermissionService
        >
    with $Provider<PermissionService> {
  PermissionServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionServiceHash();

  @$internal
  @override
  $ProviderElement<PermissionService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PermissionService create(Ref ref) {
    return permissionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionService>(value),
    );
  }
}

String _$permissionServiceHash() => r'ac34542c9d12a120dc6f4a97837b4a8d8b53cc3b';

/// The current OS answer for [permission], for a screen that shows it (an
/// "allowed / not allowed" row). Read again when the app comes back after a
/// long absence (resume_checks.dart). Asking still goes through
/// `ensurePermission`.

@ProviderFor(permissionStatus)
final permissionStatusProvider = PermissionStatusFamily._();

/// The current OS answer for [permission], for a screen that shows it (an
/// "allowed / not allowed" row). Read again when the app comes back after a
/// long absence (resume_checks.dart). Asking still goes through
/// `ensurePermission`.

final class PermissionStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppPermissionStatus>,
          AppPermissionStatus,
          FutureOr<AppPermissionStatus>
        >
    with
        $FutureModifier<AppPermissionStatus>,
        $FutureProvider<AppPermissionStatus> {
  /// The current OS answer for [permission], for a screen that shows it (an
  /// "allowed / not allowed" row). Read again when the app comes back after a
  /// long absence (resume_checks.dart). Asking still goes through
  /// `ensurePermission`.
  PermissionStatusProvider._({
    required PermissionStatusFamily super.from,
    required AppPermission super.argument,
  }) : super(
         retry: null,
         name: r'permissionStatusProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$permissionStatusHash();

  @override
  String toString() {
    return r'permissionStatusProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<AppPermissionStatus> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AppPermissionStatus> create(Ref ref) {
    final argument = this.argument as AppPermission;
    return permissionStatus(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PermissionStatusProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$permissionStatusHash() => r'bffcd0aeaea307ef93fad843cc2535c8982b94d4';

/// The current OS answer for [permission], for a screen that shows it (an
/// "allowed / not allowed" row). Read again when the app comes back after a
/// long absence (resume_checks.dart). Asking still goes through
/// `ensurePermission`.

final class PermissionStatusFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<AppPermissionStatus>,
          AppPermission
        > {
  PermissionStatusFamily._()
    : super(
        retry: null,
        name: r'permissionStatusProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The current OS answer for [permission], for a screen that shows it (an
  /// "allowed / not allowed" row). Read again when the app comes back after a
  /// long absence (resume_checks.dart). Asking still goes through
  /// `ensurePermission`.

  PermissionStatusProvider call(AppPermission permission) =>
      PermissionStatusProvider._(argument: permission, from: this);

  @override
  String toString() => r'permissionStatusProvider';
}
