import 'dart:async';

import 'package:app/core/lifecycle/app_lifecycle.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/session/entities/user_entity.dart';
import 'package:app/core/session/sign_out_drafts.dart';
import 'package:app/core/storage/read_cache.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_notifier.g.dart';

/// Why the last session ended. The router reads it: after [expired] the
/// sign-in screen says so and, once signed in again, returns to the screen
/// the user was on; after [manual] it opens Home.
enum SignOutReason { manual, expired }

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
@Riverpod(keepAlive: true)
class Session extends _$Session {
  static const restoreCap = Duration(seconds: 3);
  static const restoreLimit = Duration(seconds: 10);
  static const readRetryDelay = Duration(milliseconds: 300);

  @override
  Future<AuthSessionEntity?> build() async {
    final off = ref.read(appLifecycleProvider).onResume(_readAgainIfUnknown);
    ref.onDispose(off);

    final repo = ref.read(sessionRepositoryProvider);
    final restore = _readWithRetry(repo);
    try {
      return await restore.timeout(restoreCap);
    } on TimeoutException {
      if (!repo.hasStoredSession) {
        AppLogger.warning(
          'Session restore: over ${restoreCap.inSeconds} s and none is '
          'stored; opening signed out',
        );
        unawaited(_applyIfLate(restore));
        return null;
      }
      AppLogger.warning(
        'Session restore: over ${restoreCap.inSeconds} s; a session is '
        'stored, waiting for it',
      );
      try {
        return await restore.timeout(restoreLimit - restoreCap);
      } on TimeoutException {
        const error = SessionReadException(
          'timeout',
          'The stored session did not load in time',
        );
        AppLogger.handle(error, StackTrace.current, 'Session restore');
        throw error;
      }
    }
  }

  /// One read, and one more after [readRetryDelay] if the store fails.
  Future<AuthSessionEntity?> _readWithRetry(SessionRepository repo) async {
    try {
      return await repo.read();
    } on SessionReadException catch (e) {
      AppLogger.warning('Session restore: read failed (${e.code}); retrying');
      await Future<void>.delayed(readRetryDelay);
      try {
        return await repo.read();
      } on SessionReadException catch (e, stack) {
        AppLogger.handle(
          e,
          stack,
          'Session restore: read failed twice (${e.code}); state unknown',
        );
        rethrow;
      }
    }
  }

  /// A read that finished after the app opened signed out: use it if nobody
  /// signed in meanwhile.
  Future<void> _applyIfLate(Future<AuthSessionEntity?> restore) async {
    try {
      final session = await restore;
      if (session != null && ref.mounted && state.value == null) {
        state = AsyncData(session);
      }
    } on Object catch (_) {
      // Already logged by _readWithRetry; the app stays signed out.
    }
  }

  /// Back in the foreground with the session unknown: read it again, without
  /// a loading state (the sign-in screen stays put).
  void _readAgainIfUnknown() {
    if (!state.hasError || state.hasValue) return;
    unawaited(() async {
      try {
        final session = await ref.read(sessionRepositoryProvider).read();
        if (!ref.mounted || !state.hasError) return;
        // Found: signed in. None: a real "signed out" now.
        state = AsyncData(session);
      } on SessionReadException catch (e) {
        AppLogger.warning('Session read on resume failed (${e.code})');
      }
    }());
  }

  /// Establish a new authenticated session (called after a successful login).
  /// Flips in-memory state immediately so the network layer and router see the
  /// session at once; persistence for the next launch is best-effort.
  void setSession(AuthSessionEntity session) {
    ref.read(lastSignOutProvider.notifier).set(null);
    state = AsyncData(session);
    unawaited(ref.read(sessionRepositoryProvider).persist(session));
  }

  /// End the session (the user signed out). The router watches this state
  /// and redirects to sign-in on its own, then to Home after signing in.
  ///
  /// [keepDrafts]: leave the user's unsent drafts on the device
  /// ([SignOutDrafts]); a manual sign-out clears them by default.
  Future<void> logout({bool keepDrafts = false}) =>
      _end(SignOutReason.manual, keepDrafts: keepDrafts);

  /// The server refused the session (a 401 on a signed-in call;
  /// dio_module.dart). Signs out keeping the drafts; the sign-in screen says
  /// the session expired, and signing in again returns to the same screen.
  Future<void> expire() => _end(SignOutReason.expired, keepDrafts: true);

  /// Also deletes the answers this user's reads left on the device
  /// (read_cache.dart), so the next person on the phone never sees them.
  Future<void> _end(SignOutReason reason, {required bool keepDrafts}) async {
    final userId = state.value?.user.id;
    // Best-effort: clear in-memory state regardless of whether the disk clear
    // succeeds — "signed out" shouldn't depend on that.
    await ref.read(sessionRepositoryProvider).clear();
    // Set before the state changes: the redirect reads it.
    ref.read(lastSignOutProvider.notifier).set(reason);
    state = const AsyncData(null);
    if (userId == null) return;
    try {
      await ref.read(readCacheProvider).clear(userId);
    } on Object catch (e, stack) {
      AppLogger.handle(e, stack, 'Sign-out: read cache not cleared');
    }
    if (!keepDrafts) {
      try {
        await ref.read(signOutDraftsProvider).clear(userId);
      } on Object catch (e, stack) {
        AppLogger.handle(e, stack, 'Sign-out: drafts not cleared');
      }
    }
    // Core cannot import feature providers to invalidate them here (that would
    // invert the dependency rule). Any user-scoped provider must watch
    // `currentUserProvider` (or be autoDispose) so it rebuilds/clears when the
    // session drops to null.
  }
}

/// Why the last session ended, until the next sign-in (`null` then, and
/// before any sign-out). Set by `Session`; read by the router.
// keepAlive: App-lifetime service: session.
@Riverpod(keepAlive: true)
class LastSignOut extends _$LastSignOut {
  @override
  SignOutReason? build() => null;

  void set(SignOutReason? reason) => state = reason;
}

/// The signed-in user, or `null` when signed out or still restoring.
/// Reactive: rebuilds on login/logout. Never exposes the token.
// keepAlive: App-lifetime service: session.
@Riverpod(keepAlive: true)
UserEntity? currentUser(Ref ref) =>
    ref.watch(sessionProvider.select((s) => s.value?.user));

/// Whether a session exists. `false` while restoring from cache — the router
/// holds on splash using `sessionProvider.isLoading`, so screens never see
/// that ambiguous state.
// keepAlive: App-lifetime service: session.
@Riverpod(keepAlive: true)
bool isSignedIn(Ref ref) =>
    ref.watch(sessionProvider.select((s) => s.value != null));
