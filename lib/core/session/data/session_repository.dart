import 'dart:convert';

import 'package:app/core/network/clients_lib.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/session/data/session_cache_model.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/storage/secure_storage_provider.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/storage/storage_keys.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'session_repository.g.dart';

/// The Keychain/Keystore could not be read: an error, not "no session"
/// (.claude/rules/native-bridges.md). [code] is the platform's error code,
/// for the logs and field reports.
class SessionReadException implements Exception {
  const SessionReadException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'SessionReadException($code): $message';
}

/// Persists the current session in the encrypted, Keychain/Keystore-backed
/// store. The token must never sit in plaintext prefs, so this is the only
/// place the session is written to disk.
///
/// A read has three results, kept apart (.claude/rules/native-bridges.md):
/// the session (found), `null` (none stored, or a stored copy this version
/// can't parse, which is cleared), or a thrown [SessionReadException] (the
/// store failed to answer: the session may well be there). Writes and clears
/// log and swallow failures.
abstract class SessionRepository {
  /// The stored session, `null` when there is none. Throws
  /// [SessionReadException] when the secure store fails to answer.
  Future<AuthSessionEntity?> read();

  /// Persist [session] for the next launch.
  Future<void> persist(AuthSessionEntity session);

  /// Remove any persisted session.
  Future<void> clear();

  /// Whether a session was stored the last time this device knew, from a
  /// plain marker that is quick to read (no Keychain). Decides what a slow
  /// restore opens as (`Session`): signed out only when this is false.
  bool get hasStoredSession;
}

class SessionRepositoryImpl implements SessionRepository {
  const SessionRepositoryImpl(this._secureStorage, this._prefs);

  final FlutterSecureStorage _secureStorage;
  final SharedPreferences _prefs;

  @override
  bool get hasStoredSession =>
      _prefs.getBool(PreferenceKeys.sessionStored) ?? false;

  Future<void> _mark({required bool stored}) async {
    try {
      stored
          ? await _prefs.setBool(PreferenceKeys.sessionStored, true)
          : await _prefs.remove(PreferenceKeys.sessionStored);
    } on Object catch (e) {
      AppLogger.warning('Failed to update the session marker: $e');
    }
  }

  @override
  Future<AuthSessionEntity?> read() async {
    final String? raw;
    try {
      raw = await _secureStorage.read(key: SecureStorageKeys.authSession);
    } on PlatformException catch (e) {
      throw SessionReadException(e.code, e.message ?? '');
    } on Object catch (e) {
      throw SessionReadException('unknown', '$e');
    }
    if (raw == null) return null;
    try {
      final session = SessionCacheModel.fromJson(
        json.decode(raw) as Map<String, dynamic>,
      ).toEntity();
      // A session stored before the marker existed gets one now.
      if (!hasStoredSession) await _mark(stored: true);
      return session;
    } catch (e) {
      // Self-healing: a stale/incompatible cache shouldn't keep failing on
      // every launch, so clear it and treat the user as signed out.
      AppLogger.warning('Discarding unreadable session cache: $e');
      await clear();
      return null;
    }
  }

  @override
  Future<void> persist(AuthSessionEntity session) async {
    try {
      await _secureStorage.write(
        key: SecureStorageKeys.authSession,
        value: json.encode(SessionCacheModel.fromEntity(session).toJson()),
      );
      await _mark(stored: true);
    } catch (e) {
      AppLogger.warning('Failed to persist session: $e');
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _secureStorage.delete(key: SecureStorageKeys.authSession);
    } catch (e) {
      AppLogger.warning('Failed to clear session: $e');
    } finally {
      await _mark(stored: false);
    }
  }
}

// keepAlive: App-lifetime service: session.
@Riverpod(keepAlive: true)
SessionRepository sessionRepository(Ref ref) =>
    SessionRepositoryImpl(ref.secureStorage, ref.sharedPreferences);
