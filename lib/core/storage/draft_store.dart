import 'dart:convert';

import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'draft_store.g.dart';

/// A long form's unsent fields, kept on the device per user and form
/// (`FormDraft` writes and reads them). Plain `SharedPreferences`: never a
/// password or token in a draft.
///
/// A manual sign-out deletes the user's drafts; a sign-out because the
/// session expired (a 401) keeps them (`signOutDraftsProvider`).
class DraftStore {
  DraftStore(this._prefs);

  final SharedPreferences _prefs;

  /// The account of a user who isn't signed in.
  static const String guest = 'guest';

  static const String _prefix = 'draft/';

  static String _key(String userId, String formId) => '$_prefix$userId/$formId';

  /// [userId]'s saved draft of [formId]: its fields and when it was saved,
  /// or `null` when there is none (or it can't be read).
  ({Map<String, Object?> fields, DateTime savedAt})? read(
    String userId,
    String formId,
  ) {
    final raw = _prefs.getString(_key(userId, formId));
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      return (
        fields: (json['fields']! as Map).cast<String, Object?>(),
        savedAt: DateTime.parse(json['savedAt']! as String),
      );
    } on Object catch (e, s) {
      AppLogger.handle(e, s, 'Draft: unreadable, dropped');
      return null;
    }
  }

  /// Saves [fields] (JSON values) as [userId]'s draft of [formId].
  Future<void> save(
    String userId,
    String formId,
    Map<String, Object?> fields,
  ) => _prefs.setString(
    _key(userId, formId),
    jsonEncode({'savedAt': DateTime.now().toIso8601String(), 'fields': fields}),
  );

  /// Deletes [userId]'s draft of [formId].
  Future<void> remove(String userId, String formId) =>
      _prefs.remove(_key(userId, formId));

  /// Deletes every draft of [userId].
  Future<void> removeAll(String userId) async {
    final mine = _prefs.getKeys().where(
      (k) => k.startsWith('$_prefix$userId/'),
    );
    for (final key in mine.toList()) {
      await _prefs.remove(key);
    }
  }
}

// keepAlive: App-lifetime service: storage.
@Riverpod(keepAlive: true)
DraftStore draftStore(Ref ref) =>
    DraftStore(ref.watch(sharedPreferencesProvider));
