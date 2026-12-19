// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The single source of truth for the current session — a **core** concern,
/// not owned by any feature. Holds `AsyncValue<AuthSessionEntity?>`:
/// `isLoading` while restoring from cache, `null` when signed out, and an
/// error ([SessionReadException]) when the stored session couldn't be read:
/// **unknown**, never "signed out".
///
/// - Features **read** the session through [currentUserProvider] and
///   [isSignedInProvider] — reactive, and token-free.
/// - Features **write** only through `sessionProvider.notifier`
///   ([setSession] after login, [logout]). The network layer calls [expire]
///   on a 401.
/// - Only `core/network` (the token) and `lib/router` (the redirect) read this
///   provider's state directly.
///
/// **Restore at launch** is capped at [restoreCap] (3 s). Past it, the app
/// opens signed out only when no session is stored
/// (`SessionRepository.hasStoredSession`); with one stored it waits for it,
/// up to [restoreLimit] (10 s), and is signed in from it. A secure-store read
/// error is retried once after [readRetryDelay]; a second error leaves the
/// state unknown (logged with its code), keeps the stored session on disk,
/// and is read again quietly each time the app comes back to the foreground.
// keepAlive: App-lifetime service: session.

@ProviderFor(Session)
final sessionProvider = SessionProvider._();

/// The single source of truth for the current session — a **core** concern,
/// not owned by any feature. Holds `AsyncValue<AuthSessionEntity?>`:
/// `isLoading` while restoring from cache, `null` when signed out, and an
/// error ([SessionReadException]) when the stored session couldn't be read:
/// **unknown**, never "signed out".
///
/// - Features **read** the session through [currentUserProvider] and
///   [isSignedInProvider] — reactive, and token-free.
/// - Features **write** only through `sessionProvider.notifier`
///   ([setSession] after login, [logout]). The network layer calls [expire]
///   on a 401.
/// - Only `core/network` (the token) and `lib/router` (the redirect) read this
///   provider's state directly.
///
/// **Restore at launch** is capped at [restoreCap] (3 s). Past it, the app
/// opens signed out only when no session is stored
/// (`SessionRepository.hasStoredSession`); with one stored it waits for it,
/// up to [restoreLimit] (10 s), and is signed in from it. A secure-store read
/// error is retried once after [readRetryDelay]; a second error leaves the
/// state unknown (logged with its code), keeps the stored session on disk,
/// and is read again quietly each time the app comes back to the foreground.
// keepAlive: App-lifetime service: session.
final class SessionProvider
    extends $AsyncNotifierProvider<Session, AuthSessionEntity?> {
  /// The single source of truth for the current session — a **core** concern,
  /// not owned by any feature. Holds `AsyncValue<AuthSessionEntity?>`:
  /// `isLoading` while restoring from cache, `null` when signed out, and an
  /// error ([SessionReadException]) when the stored session couldn't be read:
  /// **unknown**, never "signed out".
  ///
  /// - Features **read** the session through [currentUserProvider] and
  ///   [isSignedInProvider] — reactive, and token-free.
  /// - Features **write** only through `sessionProvider.notifier`
  ///   ([setSession] after login, [logout]). The network layer calls [expire]
  ///   on a 401.
  /// - Only `core/network` (the token) and `lib/router` (the redirect) read this
  ///   provider's state directly.
  ///
  /// **Restore at launch** is capped at [restoreCap] (3 s). Past it, the app
  /// opens signed out only when no session is stored
  /// (`SessionRepository.hasStoredSession`); with one stored it waits for it,
  /// up to [restoreLimit] (10 s), and is signed in from it. A secure-store read
  /// error is retried once after [readRetryDelay]; a second error leaves the
  /// state unknown (logged with its code), keeps the stored session on disk,
  /// and is read again quietly each time the app comes back to the foreground.
  // keepAlive: App-lifetime service: session.
  SessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionHash();

  @$internal
  @override
  Session create() => Session();
}

String _$sessionHash() => r'e880213e51ea6a94dfd975d030ac35c37c3f5070';

/// The single source of truth for the current session — a **core** concern,
/// not owned by any feature. Holds `AsyncValue<AuthSessionEntity?>`:
/// `isLoading` while restoring from cache, `null` when signed out, and an
/// error ([SessionReadException]) when the stored session couldn't be read:
/// **unknown**, never "signed out".
///
/// - Features **read** the session through [currentUserProvider] and
///   [isSignedInProvider] — reactive, and token-free.
/// - Features **write** only through `sessionProvider.notifier`
///   ([setSession] after login, [logout]). The network layer calls [expire]
///   on a 401.
/// - Only `core/network` (the token) and `lib/router` (the redirect) read this
///   provider's state directly.
///
/// **Restore at launch** is capped at [restoreCap] (3 s). Past it, the app
/// opens signed out only when no session is stored
/// (`SessionRepository.hasStoredSession`); with one stored it waits for it,
/// up to [restoreLimit] (10 s), and is signed in from it. A secure-store read
/// error is retried once after [readRetryDelay]; a second error leaves the
/// state unknown (logged with its code), keeps the stored session on disk,
/// and is read again quietly each time the app comes back to the foreground.
// keepAlive: App-lifetime service: session.

abstract class _$Session extends $AsyncNotifier<AuthSessionEntity?> {
  FutureOr<AuthSessionEntity?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<AuthSessionEntity?>, AuthSessionEntity?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AuthSessionEntity?>, AuthSessionEntity?>,
              AsyncValue<AuthSessionEntity?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Why the last session ended, until the next sign-in (`null` then, and
/// before any sign-out). Set by `Session`; read by the router.
// keepAlive: App-lifetime service: session.

@ProviderFor(LastSignOut)
final lastSignOutProvider = LastSignOutProvider._();

/// Why the last session ended, until the next sign-in (`null` then, and
/// before any sign-out). Set by `Session`; read by the router.
// keepAlive: App-lifetime service: session.
final class LastSignOutProvider
    extends $NotifierProvider<LastSignOut, SignOutReason?> {
  /// Why the last session ended, until the next sign-in (`null` then, and
  /// before any sign-out). Set by `Session`; read by the router.
  // keepAlive: App-lifetime service: session.
  LastSignOutProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastSignOutProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastSignOutHash();

  @$internal
  @override
  LastSignOut create() => LastSignOut();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SignOutReason? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SignOutReason?>(value),
    );
  }
}

String _$lastSignOutHash() => r'6dad27438fd6e4fa3d2664b5c7c5ebad58137425';

/// Why the last session ended, until the next sign-in (`null` then, and
/// before any sign-out). Set by `Session`; read by the router.
// keepAlive: App-lifetime service: session.

abstract class _$LastSignOut extends $Notifier<SignOutReason?> {
  SignOutReason? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SignOutReason?, SignOutReason?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SignOutReason?, SignOutReason?>,
              SignOutReason?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The signed-in user, or `null` when signed out or still restoring.
/// Reactive: rebuilds on login/logout. Never exposes the token.
// keepAlive: App-lifetime service: session.

@ProviderFor(currentUser)
final currentUserProvider = CurrentUserProvider._();

/// The signed-in user, or `null` when signed out or still restoring.
/// Reactive: rebuilds on login/logout. Never exposes the token.
// keepAlive: App-lifetime service: session.

final class CurrentUserProvider
    extends $FunctionalProvider<UserEntity?, UserEntity?, UserEntity?>
    with $Provider<UserEntity?> {
  /// The signed-in user, or `null` when signed out or still restoring.
  /// Reactive: rebuilds on login/logout. Never exposes the token.
  // keepAlive: App-lifetime service: session.
  CurrentUserProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentUserProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentUserHash();

  @$internal
  @override
  $ProviderElement<UserEntity?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UserEntity? create(Ref ref) {
    return currentUser(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UserEntity? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UserEntity?>(value),
    );
  }
}

String _$currentUserHash() => r'a9e866e444a13094de996ae860a777d9a12367a8';

/// Whether a session exists. `false` while restoring from cache — the router
/// holds on splash using `sessionProvider.isLoading`, so screens never see
/// that ambiguous state.
// keepAlive: App-lifetime service: session.

@ProviderFor(isSignedIn)
final isSignedInProvider = IsSignedInProvider._();

/// Whether a session exists. `false` while restoring from cache — the router
/// holds on splash using `sessionProvider.isLoading`, so screens never see
/// that ambiguous state.
// keepAlive: App-lifetime service: session.

final class IsSignedInProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether a session exists. `false` while restoring from cache — the router
  /// holds on splash using `sessionProvider.isLoading`, so screens never see
  /// that ambiguous state.
  // keepAlive: App-lifetime service: session.
  IsSignedInProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isSignedInProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isSignedInHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isSignedIn(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isSignedInHash() => r'0c98504d84e2719fdc333a6d3f8420f2f1294a29';
