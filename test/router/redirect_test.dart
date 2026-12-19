import 'package:app/core/config/app_config.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/session/entities/user_entity.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/router/redirect.dart';
import 'package:flutter_test/flutter_test.dart';

class _SignedOut implements SessionRepository {
  @override
  bool get hasStoredSession => false;
  @override
  Future<AuthSessionEntity?> read() async => null;
  @override
  Future<void> persist(AuthSessionEntity session) async {}
  @override
  Future<void> clear() async {}
}

const _session = AuthSessionEntity(
  token: 't',
  user: UserEntity(
    id: '1',
    role: 0,
    name: 'n',
    phone: '07700000001',
    createdAt: '2026-01-01',
  ),
);

void main() {
  group('appRedirect', () {
    String? go(
      String loc, {
      bool restoring = false,
      bool signedIn = false,
      bool handBack = false,
      SignInMode mode = SignInMode.required,
    }) => appRedirect(
      location: loc,
      restoring: restoring,
      signedIn: signedIn,
      handBack: handBack,
      mode: mode,
    );

    test('restoring holds on the splash', () {
      expect(go(RouteNames.home, restoring: true), RouteNames.splash);
    });
    test('sign-in required: signed out goes to sign-in', () {
      expect(go(RouteNames.home), RouteNames.login);
      expect(go(RouteNames.login), isNull);
    });
    test('guest mode: signed out browses', () {
      expect(go(RouteNames.home, mode: SignInMode.guest), isNull);
      expect(go(RouteNames.splash, mode: SignInMode.guest), RouteNames.home);
    });
    test('guest mode: a signed-out user opening a signed-in-only screen '
        'goes to sign-in', () {
      const orders = '/orders';
      // `mode` goes through a parameter: in a guest-mode app the literal
      // equals appRedirect's default and the analyzer flags it as redundant.
      String? guest(
        String loc, {
        bool signedIn = false,
        SignInMode mode = SignInMode.guest,
      }) => appRedirect(
        location: loc,
        restoring: false,
        signedIn: signedIn,
        mode: mode,
        signedInOnly: const {orders},
      );
      expect(guest(orders), RouteNames.login);
      expect(guest(orders, signedIn: true), isNull);
    });
    test('no sign-in: everyone goes straight in', () {
      expect(go(RouteNames.splash, mode: SignInMode.none), RouteNames.home);
      expect(go(RouteNames.home, mode: SignInMode.none), isNull);
    });
    test('signed in leaves sign-in, unless a hand-back is waiting', () {
      expect(go(RouteNames.login, signedIn: true), RouteNames.home);
      expect(go(RouteNames.login, signedIn: true, handBack: true), isNull);
    });
    group('a location restored after process death or opened by a link', () {
      const order = '/orders/42?tab=items';
      final splashKeeping = Uri(
        path: RouteNames.splash,
        queryParameters: {'from': order},
      ).toString();

      String? leave({
        required bool signedIn,
        SignInMode mode = SignInMode.required,
        String? from = order,
        Set<String> signedInOnly = const {},
      }) => appRedirect(
        location: RouteNames.splash,
        restoring: false,
        signedIn: signedIn,
        mode: mode,
        from: from,
        signedInOnly: signedInOnly,
      );

      test('waits on the splash while the session restores', () {
        expect(
          appRedirect(
            location: '/orders/42',
            here: order,
            restoring: true,
            signedIn: false,
          ),
          splashKeeping,
        );
      });

      test('signed in, the splash opens it', () {
        expect(leave(signedIn: true), order);
      });

      test('sign-in required and signed out: sign-in, then it', () {
        expect(
          leave(signedIn: false),
          Uri(
            path: RouteNames.login,
            queryParameters: {'from': order},
          ).toString(),
        );
      });

      test(
        'guest mode: opens it, or sign-in first when it needs an account',
        () {
          expect(leave(signedIn: false, mode: SignInMode.guest), order);
          expect(
            leave(
              signedIn: false,
              mode: SignInMode.guest,
              signedInOnly: {'/orders/42'},
            ),
            startsWith(RouteNames.login),
          );
        },
      );

      test('no sign-in: opens it', () {
        expect(leave(signedIn: false, mode: SignInMode.none), order);
      });

      test('a kept location outside the app opens Home instead', () {
        expect(
          leave(signedIn: true, from: '//evil.example/x'),
          RouteNames.home,
        );
        expect(
          leave(signedIn: true, from: 'https://evil.example'),
          RouteNames.home,
        );
      });
    });

    test('the handover goes to the debug start route when it is set', () {
      String? hand(String loc, {bool signedIn = true, SignInMode? mode}) =>
          appRedirect(
            location: loc,
            restoring: false,
            signedIn: signedIn,
            start: '/debug/screen',
            mode: mode ?? SignInMode.required,
          );
      expect(hand(RouteNames.splash), '/debug/screen');
      expect(hand(RouteNames.login), '/debug/screen');
      expect(
        hand(RouteNames.splash, signedIn: false, mode: SignInMode.none),
        '/debug/screen',
      );
      // Signed out with sign-in required: sign-in still comes first.
      expect(hand(RouteNames.splash, signedIn: false), RouteNames.login);
    });
  });
}
