// Rules for the last good answer of a read (lib/core/storage/read_cache.dart):
// a read that opted in keeps its last good answer per signed-in user; when
// the server can't be reached (a transient failure) that answer is shown,
// marked with its save time; never on a 4xx; a guest never sees a user's
// answers (CLAUDE.md rule 20); sign-out deletes that user's answers; tokens
// and secrets are never stored. On a cold start offline, a screen with a
// saved answer shows it with "updated X ago"; one without shows the full
// no-connection error with Retry.
import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/errors/failures.dart';
import 'package:app/core/errors/retry_policy.dart';
import 'package:app/core/errors/safe_repository_call.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/session/entities/user_entity.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/storage/read_cache.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/usecase/cached.dart';
import 'package:app/core/utils/either.dart';
import 'package:app/core/widgets/state_ui/app_async_view.dart';
import 'package:app/core/widgets/state_ui/last_updated_label.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

const _key = ReadKey('/items', {'page': 1});
const _codec = ReadCodec<List<String>>(_fromJson, _toJson);
List<String> _fromJson(dynamic json) => [
  for (final e in json as List<dynamic>) e as String,
];
Object? _toJson(List<String> items) => items;

/// A repository whose one read opted in; [answer] plays the server.
class _Repo with SafeRepositoryCall, CachedReads {
  _Repo(this.readCache);

  @override
  final ReadCache readCache;
  late Future<List<String>> Function() answer;

  Future<Either<Failure, Cached<List<String>>>> items() => cachedRead(
    _key,
    () => answer(),
    codec: _codec,
    toEntity: (items) => items,
  );
}

class _Sessions implements SessionRepository {
  @override
  bool get hasStoredSession => cached != null;
  _Sessions(this.cached);
  AuthSessionEntity? cached;
  @override
  Future<AuthSessionEntity?> read() async => cached;
  @override
  Future<void> persist(AuthSessionEntity session) async => cached = session;
  @override
  Future<void> clear() async => cached = null;
}

UserEntity _user(String id) => UserEntity(
  id: id,
  role: 0,
  name: 'User $id',
  phone: '07700000000',
  createdAt: '2026-01-01',
);

void main() {
  late SharedPreferences prefs;
  String? userId;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    userId = 'u1';
  });

  _Repo repo() => _Repo(ReadCache(prefs, userId: () => userId));

  group('cachedRead', () {
    test('a good answer is returned fresh (no save time) and saved', () async {
      final r = repo()..answer = () async => ['a', 'b'];
      final result = await r.items();
      final fresh = (result as Right<Failure, Cached<List<String>>>).value;
      expect(fresh.data, ['a', 'b']);
      expect(fresh.savedAt, isNull);
      expect(prefs.getKeys().where((k) => k.contains('/items')), hasLength(1));
    });

    for (final (name, exception) in <(String, Exception)>[
      ('no connection', const NetworkException('')),
      ('a timeout', const RequestTimeoutException()),
      ('a 5xx', const ServerException('')),
      ('a 429', const RateLimitedException()),
    ]) {
      test(
        '$name with a saved answer: that answer, with its save time',
        () async {
          final saved = DateTime.utc(2026, 12, 19, 9);
          final r = repo();
          await withClock(Clock.fixed(saved), () async {
            r.answer = () async => ['a'];
            await r.items();
          });
          r.answer = () async => throw exception;

          final result = await r.items();
          final cached = (result as Right<Failure, Cached<List<String>>>).value;
          expect(cached.data, ['a']);
          expect(cached.savedAt, saved);
          expect(cached.fromCache, isTrue);
        },
      );
    }

    test('a 4xx is the failure, even with a saved answer', () async {
      final r = repo()..answer = () async => ['a'];
      await r.items();
      r.answer = () async => throw const NotFoundException('');
      expect((await r.items()).isLeft, isTrue);
      r.answer = () async => throw const ForbiddenException('');
      expect((await r.items()).isLeft, isTrue);
    });

    test(
      'no connection and nothing saved: the no-connection failure',
      () async {
        final r = repo()..answer = () async => throw const NetworkException('');
        final result = await r.items();
        expect((result as Left).value, isA<NetworkFailure>());
      },
    );

    test('a guest never sees what a signed-in user saved', () async {
      final r = repo()..answer = () async => ['private'];
      await r.items();

      userId = null; // signed out: the guest space
      r.answer = () async => throw const NetworkException('');
      expect((await r.items()).isLeft, isTrue);

      userId = 'u2'; // another user
      expect((await r.items()).isLeft, isTrue);
    });

    test('an answer that arrives after sign-out is not saved', () async {
      final r = repo()
        ..answer = () async {
          userId = null; // signed out while the request ran
          return ['private'];
        };
      await r.items();
      expect(
        prefs.getKeys().where((k) => k.startsWith(ReadCache.prefix)),
        isEmpty,
      );
    });

    test('an answer holding a token or a secret is never saved', () async {
      final cache = ReadCache(prefs, userId: () => 'u1');
      await cache.write('u1', _key, {
        'user': {'name': 'A', 'accessToken': 'abc'},
      });
      await cache.write('u1', const ReadKey('/b'), [
        {'password': 'x'},
      ]);
      expect(
        prefs.getKeys().where((k) => k.startsWith(ReadCache.prefix)),
        isEmpty,
      );
    });
  });

  test(
    'sign-out deletes that user\'s saved answers, and only theirs',
    () async {
      final cache = ReadCache(prefs, userId: () => 'u1');
      await cache.write('u1', _key, ['mine']);
      await cache.write('u2', _key, ['theirs']);
      await cache.write('guest', _key, ['public']);

      final container = ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          sessionRepositoryProvider.overrideWithValue(
            _Sessions(AuthSessionEntity(token: 't', user: _user('u1'))),
          ),
        ],
      );
      await container.read(sessionProvider.future);
      await container.read(sessionProvider.notifier).logout();

      expect(cache.read('u1', _key), isNull);
      expect(cache.read('u2', _key)?.json, ['theirs']);
      expect(cache.read('guest', _key)?.json, ['public']);
    },
  );

  group('cold start offline', () {
    final en = lookupAppLocalizations(const Locale('en'));

    /// The app opening with no connection: a new provider, the server
    /// unreachable, the retry policy told the app is offline.
    Future<void> openOffline(WidgetTester tester) async {
      final r = repo()..answer = () async => throw const NetworkException('');
      final items = FutureProvider<Cached<List<String>>>((ref) async {
        final result = await r.items();
        return result.fold((f) => throw f, (v) => v);
      });
      await pumpApp(
        tester,
        ProviderScope(
          retry: (count, error) => appRetry(count, error, offline: true),
          child: Consumer(
            builder: (context, ref, _) => AppAsyncView<Cached<List<String>>>(
              value: ref.watch(items),
              skeleton: (_) => const Text('bones'),
              data: (_, c) =>
                  Column(children: [for (final i in c.data) Text(i)]),
              onRetry: () => ref.invalidate(items),
            ),
          ),
        ),
        locale: const Locale('en'),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('with a saved answer: the data and "updated X ago", no error', (
      tester,
    ) async {
      final saved = DateTime(2026, 12, 19, 9);
      await ReadCache(prefs, userId: () => 'u1').write('u1', _key, ['Basra']);
      // Pretend it was saved two hours before this run.
      final raw = prefs.getString('${ReadCache.prefix}u1/${_key.id}')!;
      await prefs.setString(
        '${ReadCache.prefix}u1/${_key.id}',
        raw.replaceFirst(
          RegExp('"savedAt":"[^"]+"'),
          '"savedAt":"${saved.toUtc().toIso8601String()}"',
        ),
      );

      await withClock(Clock.fixed(DateTime(2026, 12, 19, 11)), () async {
        await openOffline(tester);
        expect(find.text('Basra'), findsOneWidget);
        expect(find.byType(LastUpdatedLabel), findsOneWidget);
        expect(find.text(en.updatedAgo(en.timeAgoHours(2))), findsOneWidget);
        expect(find.text(en.retry), findsNothing);
      });
    });

    testWidgets('with nothing saved: the full no-connection error with Retry', (
      tester,
    ) async {
      await openOffline(tester);
      expect(find.text(en.noConnection), findsOneWidget);
      expect(find.text(en.retry), findsOneWidget);
    });
  });
}
