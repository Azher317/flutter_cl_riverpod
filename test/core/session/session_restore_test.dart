// Rules for keeping the user's session (lib/core/session/session_notifier.dart,
// run 6): restore at launch is capped at 3 s and opens signed out only when
// no session is stored; a secure-store read error is retried once and then
// leaves the session unknown (never signed out, the stored copy kept) and
// is read again when the app comes back; a 401 sign-out keeps the drafts, a
// manual one clears them.
import 'dart:async';

import 'package:app/core/errors/retry_policy.dart';
import 'package:app/core/lifecycle/app_lifecycle.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/session/entities/user_entity.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/session/sign_out_drafts.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _session = AuthSessionEntity(
  token: 't',
  user: UserEntity(
    id: '7',
    role: 0,
    name: 'n',
    phone: '07700000001',
    createdAt: '2026-01-01',
  ),
);

/// A secure store the test controls: each read answers from [answers]
/// (a session, null, an error, or a completer still pending).
class _Store implements SessionRepository {
  _Store({required this.stored, required this.answers});

  final bool stored;
  final List<Object?> answers;
  int reads = 0;
  int clears = 0;

  @override
  bool get hasStoredSession => stored;

  @override
  Future<AuthSessionEntity?> read() async {
    final answer = answers[reads < answers.length ? reads : answers.length - 1];
    reads++;
    return switch (answer) {
      final Completer<AuthSessionEntity?> c => c.future,
      final SessionReadException e => throw e,
      final AuthSessionEntity s => s,
      _ => null,
    };
  }

  @override
  Future<void> persist(AuthSessionEntity session) async {}

  @override
  Future<void> clear() async => clears++;
}

class _Drafts implements SignOutDrafts {
  final cleared = <String>[];

  @override
  Future<void> clear(String userId) async => cleared.add(userId);
}

const _keychainError = SessionReadException(
  '-25308',
  'interaction not allowed',
);

void main() {
  late ProviderContainer container;

  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  ProviderContainer start(_Store store, {_Drafts? drafts}) {
    // The app's retry policy (main.dart): a read error is never retried by
    // Riverpod itself, only by Session.
    container = ProviderContainer.test(
      retry: appRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionRepositoryProvider.overrideWithValue(store),
        signOutDraftsProvider.overrideWithValue(drafts ?? _Drafts()),
      ],
    )..listen(sessionProvider, (_, _) {});
    return container;
  }

  AsyncValue<AuthSessionEntity?> session() => container.read(sessionProvider);

  Future<void> wait(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  group('restore at launch is capped at 3 s', () {
    testWidgets('nothing stored: opens signed out at 3 s', (tester) async {
      start(_Store(stored: false, answers: [Completer<AuthSessionEntity?>()]));
      await wait(tester, 2999);
      expect(session().isLoading, isTrue);
      await wait(tester, 1);
      expect(session().isLoading, isFalse);
      expect(session().value, isNull);
      expect(session().hasError, isFalse);
    });

    testWidgets('a session stored: still waiting at 3 s, signed in from it '
        'when it loads', (tester) async {
      final slow = Completer<AuthSessionEntity?>();
      start(_Store(stored: true, answers: [slow]));
      await wait(tester, 3000);
      expect(session().isLoading, isTrue);
      slow.complete(_session);
      await wait(tester, 1);
      expect(session().value, _session);
    });

    testWidgets('a session stored that never loads: unknown at 10 s, never '
        'signed out', (tester) async {
      final store = _Store(
        stored: true,
        answers: [Completer<AuthSessionEntity?>()],
      );
      start(store);
      await wait(tester, 10000);
      expect(session().hasError, isTrue);
      expect(session().value, isNull);
      expect(store.clears, 0);
    });

    testWidgets('a fast store opens at once', (tester) async {
      start(_Store(stored: true, answers: [_session]));
      await wait(tester, 1);
      expect(session().value, _session);
    });
  });

  group('a secure-store read error is not "no session"', () {
    testWidgets('one error: read again once, signed in', (tester) async {
      final store = _Store(stored: true, answers: [_keychainError, _session]);
      start(store);
      await wait(tester, 400);
      expect(store.reads, 2);
      expect(session().value, _session);
    });

    testWidgets('two errors: unknown (not signed out), the stored session '
        'kept, read again when the app comes back', (tester) async {
      final store = _Store(
        stored: true,
        answers: [_keychainError, _keychainError, _session],
      );
      start(store);
      await wait(tester, 400);
      expect(store.reads, 2);
      expect(session().hasError, isTrue);
      expect(session().error, isA<SessionReadException>());
      expect(container.read(isSignedInProvider), isFalse);
      expect(store.clears, 0);

      final lifecycle = container.read(appLifecycleProvider)
        ..changed(AppLifecycleState.hidden);
      await wait(tester, 1000);
      lifecycle.changed(AppLifecycleState.resumed);
      await wait(tester, 1);
      expect(store.reads, 3);
      expect(session().value, _session);
    });
  });

  group('sign-out and drafts', () {
    testWidgets('a 401 sign-out keeps the drafts and says it expired', (
      tester,
    ) async {
      final drafts = _Drafts();
      start(_Store(stored: true, answers: [_session]), drafts: drafts);
      await wait(tester, 1);
      await container.read(sessionProvider.notifier).expire();
      expect(session().value, isNull);
      expect(drafts.cleared, isEmpty);
      expect(container.read(lastSignOutProvider), SignOutReason.expired);
    });

    testWidgets('a manual sign-out clears the drafts', (tester) async {
      final drafts = _Drafts();
      start(_Store(stored: true, answers: [_session]), drafts: drafts);
      await wait(tester, 1);
      await container.read(sessionProvider.notifier).logout();
      expect(drafts.cleared, ['7']);
      expect(container.read(lastSignOutProvider), SignOutReason.manual);
    });

    testWidgets('a manual sign-out may keep them', (tester) async {
      final drafts = _Drafts();
      start(_Store(stored: true, answers: [_session]), drafts: drafts);
      await wait(tester, 1);
      await container.read(sessionProvider.notifier).logout(keepDrafts: true);
      expect(drafts.cleared, isEmpty);
    });

    testWidgets('signing in forgets why the last session ended', (
      tester,
    ) async {
      start(_Store(stored: true, answers: [_session]));
      await wait(tester, 1);
      await container.read(sessionProvider.notifier).expire();
      container.read(sessionProvider.notifier).setSession(_session);
      expect(container.read(lastSignOutProvider), isNull);
    });
  });
}
