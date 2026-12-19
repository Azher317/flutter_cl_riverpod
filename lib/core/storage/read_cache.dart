import 'dart:convert';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/errors/safe_repository_call.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/usecase/cached.dart';
import 'package:app/core/utils/either.dart';
import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'read_cache.g.dart';

/// Which read a cached answer belongs to: the endpoint and its parameters.
/// The signed-in user is added by [ReadCache] itself.
final class ReadKey {
  const ReadKey(this.endpoint, [this.params = const {}]);

  final String endpoint;
  final Map<String, Object?> params;

  /// `endpoint?a=1&b=2`, the parameters sorted so their order never matters.
  String get id {
    if (params.isEmpty) return endpoint;
    final keys = params.keys.toList()..sort();
    return '$endpoint?${keys.map((k) => '$k=${params[k]}').join('&')}';
  }
}

/// How a read's model is saved and read back: usually the model's own
/// `fromJson` and `toJson` ([ReadCodec.list] for a list of them).
final class ReadCodec<M> {
  const ReadCodec(this.fromJson, this.toJson);

  /// A list of [item]s.
  static ReadCodec<List<I>> list<I>(
    I Function(Map<String, dynamic> json) fromJson,
    Map<String, dynamic> Function(I item) toJson,
  ) => ReadCodec(
    (json) => [
      for (final e in json! as List<dynamic>)
        fromJson(e as Map<String, dynamic>),
    ],
    (items) => [for (final i in items) toJson(i)],
  );

  final M Function(dynamic json) fromJson;
  final Object? Function(M model) toJson;
}

/// The last good answer of the reads that opted in ([CachedReads.cachedRead]),
/// on the device, for showing when the server can't be reached.
///
/// Stored in shared_preferences: it is already in the app, the answers are
/// small JSON, and a file store would need path_provider and its own
/// cleanup. Bounded: one answer at most [maxEntryChars], at most [maxEntries]
/// per user, the oldest dropped first. Entry key:
/// `read_cache/<user id or guest>/<endpoint?params>`.
///
/// - Each user has their own space; a guest only ever reads the guest space
///   (CLAUDE.md rule 20). Signing out clears that user's space
///   (`Session.logout`).
/// - Never a token or a secret: an answer holding one of [secretKeys]
///   anywhere is not saved. Tokens live only in secure storage.
class ReadCache {
  ReadCache(this._prefs, {required this._userId});

  final SharedPreferences _prefs;
  final String? Function() _userId;

  static const prefix = 'read_cache/';
  static const maxEntryChars = 200 * 1024;
  static const maxEntries = 40;

  /// Keys whose values must never be written to plain storage.
  static const secretKeys = {
    'password',
    'token',
    'accesstoken',
    'access_token',
    'refreshtoken',
    'refresh_token',
    'otp',
    'pin',
    'secret',
  };

  /// The space reads go to now: the signed-in user's id, or `guest`.
  String get owner => _userId() ?? 'guest';

  String _storageKey(String owner, ReadKey key) => '$prefix$owner/${key.id}';

  /// The saved answer for [key] in [owner]'s space, or `null`.
  ({Object? json, DateTime savedAt})? read(String owner, ReadKey key) {
    final raw = _prefs.getString(_storageKey(owner, key));
    if (raw == null) return null;
    try {
      final entry = jsonDecode(raw) as Map<String, dynamic>;
      return (
        json: entry['data'],
        savedAt: DateTime.parse(entry['savedAt'] as String),
      );
    } on Object catch (e, stack) {
      AppLogger.handle(e, stack, 'ReadCache: unreadable entry dropped');
      remove(owner, key);
      return null;
    }
  }

  /// Saves [json] for [key] in [owner]'s space, unless it is too big or holds
  /// a secret.
  Future<void> write(String owner, ReadKey key, Object? json) async {
    if (_holdsSecret(json)) {
      AppLogger.warning('ReadCache: ${key.endpoint} holds a secret; not saved');
      return;
    }
    final raw = jsonEncode({
      'savedAt': clock.now().toUtc().toIso8601String(),
      'data': json,
    });
    if (raw.length > maxEntryChars) return;
    await _prefs.setString(_storageKey(owner, key), raw);
    await _trim(owner);
  }

  void remove(String owner, ReadKey key) =>
      _prefs.remove(_storageKey(owner, key));

  /// Deletes everything saved in [owner]'s space.
  Future<void> clear(String owner) async {
    for (final k in _keysOf(owner)) {
      await _prefs.remove(k);
    }
  }

  Iterable<String> _keysOf(String owner) =>
      _prefs.getKeys().where((k) => k.startsWith('$prefix$owner/')).toList();

  Future<void> _trim(String owner) async {
    final keys = _keysOf(owner).toList();
    if (keys.length <= maxEntries) return;
    String savedAt(String k) {
      final raw = _prefs.getString(k) ?? '';
      final match = RegExp('"savedAt":"([^"]+)"').firstMatch(raw);
      return match?.group(1) ?? '';
    }

    keys.sort((a, b) => savedAt(a).compareTo(savedAt(b)));
    for (final k in keys.take(keys.length - maxEntries)) {
      await _prefs.remove(k);
    }
  }

  static bool _holdsSecret(Object? json) => switch (json) {
    final Map<dynamic, dynamic> map => map.entries.any(
      (e) =>
          secretKeys.contains(e.key.toString().toLowerCase()) ||
          _holdsSecret(e.value),
    ),
    final List<dynamic> list => list.any(_holdsSecret),
    _ => false,
  };
}

/// The app's [ReadCache]: the signed-in user's space, read at each call.
// keepAlive: App-lifetime service: storage.
@Riverpod(keepAlive: true)
ReadCache readCache(Ref ref) => ReadCache(
  ref.sharedPreferences,
  userId: () => ref.read(currentUserProvider)?.id,
);

/// Opt-in "last good answer" for a repository's reads. Swap `guard(...)` for
/// `cachedRead(...)` in the method, and return `Cached<T>`:
///
/// ```dart
/// class ItemsRepositoryImpl with SafeRepositoryCall, CachedReads
///     implements ItemsRepository {
///   ItemsRepositoryImpl(this._remote, this.readCache);
///   final ItemsRemoteDataSource _remote;
///   @override
///   final ReadCache readCache;       // ref.watch(readCacheProvider) in di/
///
///   @override
///   Future<Either<Failure, Cached<List<ItemEntity>>>> items({
///     Cancellation? cancelToken,
///   }) => cachedRead(
///     const ReadKey(Endpoints.items),
///     () => _remote.items(cancelToken: cancelToken),
///     codec: ReadCodec.list(ItemModel.fromJson, (m) => m.toJson()),
///     toEntity: (models) => [for (final m in models) m.toEntity()],
///   );
/// }
/// ```
///
/// - Success: saved for this user, returned with `savedAt: null`.
/// - A transient failure ([Failure.isTransient]: no connection, timeout, 5xx,
///   429) with a saved answer: that answer, with its save time. The screen
///   shows it with "updated X ago".
/// - Any other failure (a 4xx, a cancel, a parse error), or nothing saved:
///   the failure, as `guard()` gives it.
/// - The user is fixed when the call starts: an answer that arrives after a
///   sign-out or a switch of user is not saved.
mixin CachedReads on SafeRepositoryCall {
  ReadCache get readCache;

  Future<Either<Failure, Cached<E>>> cachedRead<M, E>(
    ReadKey key,
    Future<M> Function() call, {
    required ReadCodec<M> codec,
    required E Function(M model) toEntity,
  }) async {
    final cache = readCache;
    final owner = cache.owner;
    final result = await guard(() async {
      final model = await call();
      final entity = toEntity(model);
      await _save(cache, owner, key, codec.toJson(model));
      return Cached(entity);
    });
    if (result case Left(value: final failure) when failure.isTransient) {
      final saved = cache.read(owner, key);
      if (saved != null) {
        try {
          final entity = toEntity(codec.fromJson(saved.json));
          return Right(Cached(entity, savedAt: saved.savedAt));
        } on Object catch (e, stack) {
          AppLogger.handle(e, stack, 'ReadCache: entry no longer parses');
          cache.remove(owner, key);
        }
      }
    }
    return result;
  }

  static Future<void> _save(
    ReadCache cache,
    String owner,
    ReadKey key,
    Object? json,
  ) async {
    if (cache.owner != owner) return; // signed out or switched meanwhile
    try {
      await cache.write(owner, key, json);
    } on Object catch (e, stack) {
      // A full disk never fails the read itself.
      AppLogger.handle(e, stack, 'ReadCache: not saved');
    }
  }
}
