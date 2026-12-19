import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sign_out_drafts.g.dart';

/// What happens to the user's unsent drafts (forms kept on the device) when
/// the session ends. The structure has no draft store yet; the draft store
/// implements this and overrides [signOutDraftsProvider].
///
/// - A **manual** sign-out may clear them (`Session.logout()`): the next
///   person on the phone must not see them.
/// - A sign-out because the session **expired** (a 401,
///   `Session.expire()`) keeps them: the same person signs in again and
///   finds their work where they left it.
abstract interface class SignOutDrafts {
  /// Deletes [userId]'s drafts. Called only on a manual sign-out.
  Future<void> clear(String userId);
}

class NoSignOutDrafts implements SignOutDrafts {
  const NoSignOutDrafts();

  @override
  Future<void> clear(String userId) async {}
}

// keepAlive: App-lifetime service: session.
@Riverpod(keepAlive: true)
SignOutDrafts signOutDrafts(Ref ref) => const NoSignOutDrafts();
