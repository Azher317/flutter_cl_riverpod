import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/errors/retry_policy.dart';
import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/session/data/session_repository.dart';
import 'package:app/core/session/entities/auth_session_entity.dart';
import 'package:app/core/session/session_notifier.dart';
import 'package:app/core/utils/either.dart';
import 'package:app/features/auth/di/auth_providers.dart';
import 'package:app/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/pump_app.dart';
import '../../../../helpers/screen_sizes.dart';
import '../../fakes/auth_fakes.dart';

void main() {
  // The language the app opens in: what pumpLogin shows unless told otherwise.
  final l10n = lookupAppLocalizations(appDefaultLocale);

  /// Pumps the login screen over [repo]; returns the container so a test can
  /// read the session.
  Future<ProviderContainer> pumpLogin(
    WidgetTester tester,
    FakeAuthRepository repo, {
    Locale? locale,
    Size? size,
  }) async {
    final container = ProviderContainer.test(
      retry: appRetry,
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        sessionRepositoryProvider.overrideWithValue(FakeSessionRepository()),
      ],
    );
    // The app restores the session before login is reachable (the router
    // holds on splash until then); do the same here.
    await container.read(sessionProvider.future);
    await pumpApp(
      tester,
      UncontrolledProviderScope(
        container: container,
        child: const LoginScreen(),
      ),
      locale: locale,
      size: size,
      messenger: true,
    );
    return container;
  }

  Finder phoneField() => find.byType(TextField).at(0);
  Finder passwordField() => find.byType(TextField).at(1);

  Future<void> fillAndSubmit(WidgetTester tester) async {
    await tester.enterText(phoneField(), '07701234567');
    await tester.enterText(passwordField(), 'secret1');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
  }

  testWidgets('the login label takes the filled button\'s own colour', (
    tester,
  ) async {
    await pumpLogin(tester, FakeAuthRepository(const Right(testSession)));
    final label = tester.renderObject<RenderParagraph>(find.text(l10n.login));
    final scheme = Theme.of(tester.element(find.byType(Scaffold).first))
        .colorScheme;
    // CustomText set the body colour: dark text on the filled button.
    expect(label.text.style?.color, scheme.onPrimary);
  });

  testWidgets('submit with empty fields: shows the required message and '
      'does not call the server', (tester) async {
    final repo = FakeAuthRepository(const Right(testSession));
    await pumpLogin(tester, repo);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text(l10n.validatorRequired), findsWidgets);
    expect(repo.calls, isEmpty);
  });

  testWidgets('loading: taps are ignored at once; from 300 ms the button '
      'shows a spinner and is disabled', (tester) async {
    final gate = Completer<void>();
    final repo = FakeAuthRepository(
      const Right(testSession),
      delay: gate.future,
    );
    await pumpLogin(tester, repo);

    await fillAndSubmit(tester);

    // Before the 300 ms delay: no spinner yet, but a second tap sends nothing.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    await tester.pump();
    expect(repo.calls, hasLength(1));

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(l10n.login), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    gate.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('error: shows the localized failure, and submitting again '
      'retries', (tester) async {
    final repo = FakeAuthRepository(
      const Left<Failure, AuthSessionEntity>(
        InvalidCredentialsFailure('server text'),
      ),
    );
    final container = await pumpLogin(tester, repo);

    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.text(l10n.invalidCredentials), findsOneWidget);
    expect(container.read(isSignedInProvider), isFalse);
    expect(find.text(l10n.login), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(repo.calls, hasLength(2));
  });

  testWidgets('success: sends the typed phone and password and signs in', (
    tester,
  ) async {
    final repo = FakeAuthRepository(const Right(testSession));
    final container = await pumpLogin(tester, repo);

    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    expect(repo.calls.single.phone, '07701234567');
    expect(repo.calls.single.password, 'secret1');
    expect(container.read(sessionProvider).value, testSession);
  });

  testWidgets('a 422 puts the server\'s field messages under their fields; '
      'an unknown name goes to the general message', (tester) async {
    final repo = FakeAuthRepository(
      const Left<Failure, AuthSessionEntity>(
        ValidationFailure(
          'invalid',
          fieldErrors: {
            'phoneNumber': 'phone is blocked',
            'deviceId': 'device not allowed',
          },
        ),
      ),
    );
    await pumpLogin(tester, repo);

    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    // Under the phone field, not in the snackbar.
    expect(
      find.descendant(
        of: find.ancestor(
          of: phoneField(),
          matching: find.byType(TextFormField),
        ),
        matching: find.text('phone is blocked'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text('device not allowed'),
      ),
      findsOneWidget,
    );
    expect(find.text('phone is blocked'), findsOneWidget);

    // Editing the phone clears the server's message.
    await tester.enterText(phoneField(), '07701234568');
    await tester.pump();
    expect(find.text('phone is blocked'), findsNothing);
  });

  testWidgets('a 422 naming only known fields shows no snackbar', (
    tester,
  ) async {
    final repo = FakeAuthRepository(
      const Left<Failure, AuthSessionEntity>(
        ValidationFailure('invalid', fieldErrors: {'password': 'too common'}),
      ),
    );
    await pumpLogin(tester, repo);
    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(
      find.descendant(
        of: find.ancestor(
          of: passwordField(),
          matching: find.byType(TextFormField),
        ),
        matching: find.text('too common'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('password managers: both fields in one AutofillGroup, with '
      'phone and password hints', (tester) async {
    await pumpLogin(tester, FakeAuthRepository(const Right(testSession)));

    for (final field in [phoneField(), passwordField()]) {
      expect(
        find.ancestor(of: field, matching: find.byType(AutofillGroup)),
        findsOneWidget,
      );
    }
    expect(
      tester.widget<TextField>(phoneField()).autofillHints,
      contains(AutofillHints.telephoneNumber),
    );
    expect(
      tester.widget<TextField>(passwordField()).autofillHints,
      contains(AutofillHints.password),
    );
  });

  testWidgets('a successful sign-in tells password managers to save', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.textInput,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.textInput,
        null,
      ),
    );
    await pumpLogin(tester, FakeAuthRepository(const Right(testSession)));
    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    expect(calls, contains('TextInput.finishAutofillContext'));
  });

  testWidgets('the keyboard\'s "done" twice while signing in sends once', (
    tester,
  ) async {
    final gate = Completer<void>();
    final repo = FakeAuthRepository(
      const Right(testSession),
      delay: gate.future,
    );
    await pumpLogin(tester, repo);
    await tester.enterText(phoneField(), '07701234567');
    await tester.enterText(passwordField(), 'secret1');

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.showKeyboard(passwordField());
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(repo.calls, hasLength(1));
    gate.complete();
    await tester.pumpAndSettle();
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testAtScreenSizes('no overflow (${locale.languageCode})', (
      tester,
      size,
    ) async {
      await pumpLogin(
        tester,
        FakeAuthRepository(const Right(testSession)),
        locale: locale,
        size: size,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
