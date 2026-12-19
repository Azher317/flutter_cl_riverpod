import 'package:app/core/storage/draft_store.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sign_out_drafts.g.dart';

/// What happens to the user's unsent drafts (forms kept on the device,
/// [DraftStore]) when the session ends.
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

/// Keeps every draft (tests that don't care about drafts).
class NoSignOutDrafts implements SignOutDrafts {
  const NoSignOutDrafts();

  @override
  Future<void> clear(String userId) async {}
}

class _StoredDrafts implements SignOutDrafts {
  const _StoredDrafts(this._store);

  final DraftStore _store;

  @override
  Future<void> clear(String userId) => _store.removeAll(userId);
}

/// The drafts kept by [DraftStore].
// keepAlive: App-lifetime service: session.
@Riverpod(keepAlive: true)
SignOutDrafts signOutDrafts(Ref ref) =>
    _StoredDrafts(ref.watch(draftStoreProvider));
