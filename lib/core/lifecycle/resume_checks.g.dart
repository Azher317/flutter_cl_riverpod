// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'resume_checks.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What the app checks again when it comes back after a long absence
/// ([AppLifecycle.longAway], 5 min). Loads refresh themselves
/// (`ref.refreshWhenStale`); this does the app-wide part:
///
/// - permission states are read again (`permissionStatusProvider`): the user
///   may have changed them in the Settings app meanwhile;
/// - the app config is checked again ([AppConfigCheck]; a no-op until an
///   app adds one).
///
/// Started once by app.dart.
// keepAlive: App-lifetime service: the app lifecycle.

@ProviderFor(resumeChecks)
final resumeChecksProvider = ResumeChecksProvider._();

/// What the app checks again when it comes back after a long absence
/// ([AppLifecycle.longAway], 5 min). Loads refresh themselves
/// (`ref.refreshWhenStale`); this does the app-wide part:
///
/// - permission states are read again (`permissionStatusProvider`): the user
///   may have changed them in the Settings app meanwhile;
/// - the app config is checked again ([AppConfigCheck]; a no-op until an
///   app adds one).
///
/// Started once by app.dart.
// keepAlive: App-lifetime service: the app lifecycle.

final class ResumeChecksProvider extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// What the app checks again when it comes back after a long absence
  /// ([AppLifecycle.longAway], 5 min). Loads refresh themselves
  /// (`ref.refreshWhenStale`); this does the app-wide part:
  ///
  /// - permission states are read again (`permissionStatusProvider`): the user
  ///   may have changed them in the Settings app meanwhile;
  /// - the app config is checked again ([AppConfigCheck]; a no-op until an
  ///   app adds one).
  ///
  /// Started once by app.dart.
  // keepAlive: App-lifetime service: the app lifecycle.
  ResumeChecksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'resumeChecksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$resumeChecksHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return resumeChecks(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$resumeChecksHash() => r'ac7c0220571cadcde67ae3e52b47caa89028a1b1';
