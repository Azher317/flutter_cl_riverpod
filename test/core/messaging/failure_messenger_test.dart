// Rule: every error a user sees is the app's own short text in their
// language (lib/core/messaging/failure_messenger.dart). The backend's own
// text shows only for the "content" kinds (400/403/404/409/422); never for a
// 5xx, an unknown error, a timeout or no connection. A cancel shows nothing.
import 'package:app/core/errors/failures.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/messaging/failure_messenger.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _server = 'From the server';

void main() {
  Future<BuildContext> contextIn(WidgetTester tester, String code) async {
    late BuildContext context;
    await pumpApp(
      tester,
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
      locale: Locale(code),
      messenger: true,
    );
    return context;
  }

  for (final code in ['ar', 'en']) {
    group('localizeFailure in $code', () {
      final l10n = lookupAppLocalizations(Locale(code));

      // failure (carrying server text where it can) -> expected message.
      final table = <Failure, String>{
        const BadRequestFailure(_server): _server,
        const ForbiddenFailure(_server): _server,
        const NotFoundFailure(_server): _server,
        const ConflictFailure(_server): _server,
        const ValidationFailure(_server): _server,
        const BadRequestFailure(''): l10n.badRequest,
        const ForbiddenFailure(''): l10n.forbidden,
        const NotFoundFailure(' '): l10n.notFound,
        const ConflictFailure(''): l10n.conflict,
        const ValidationFailure(''): l10n.badRequest,
        const ServerFailure(_server): l10n.serverError,
        const NetworkFailure(_server): l10n.noConnection,
        const TimeoutFailure(): l10n.timeoutError,
        const UnknownFailure(): l10n.defaultErrorMessage,
        const UnauthorizedFailure(_server): l10n.sessionExpired,
        const InvalidCredentialsFailure(_server): l10n.invalidCredentials,
        const CacheFailure(_server): l10n.defaultErrorMessage,
        const UpdateRequiredFailure(): l10n.updateRequired,
        const MaintenanceFailure(): l10n.maintenanceError,
        const RateLimitedFailure(): l10n.rateLimitedLater,
        const RateLimitedFailure(retryAfter: Duration(seconds: 30)): l10n
            .rateLimitedSeconds(30),
        const RateLimitedFailure(retryAfter: Duration(seconds: 61)): l10n
            .rateLimitedMinutes(2),
        const RateLimitedFailure(retryAfter: Duration(minutes: 5)): l10n
            .rateLimitedMinutes(5),
        const CancelledFailure(): '',
      };

      for (final MapEntry(key: failure, value: expected) in table.entries) {
        testWidgets('${failure.runtimeType}("${failure.message}")', (
          tester,
        ) async {
          final context = await contextIn(tester, code);
          expect(context.localizeFailure(failure), expected);
          if (failure is! CancelledFailure) {
            expect(context.localizeFailure(failure), isNotEmpty);
          }
        });
      }
    });
  }

  // Rule: when the phone's internet works and only our server is down, the
  // no-connection error says the server can't be reached (run 6, part 0).
  for (final code in ['ar', 'en', 'ku']) {
    testWidgets('a no-connection error with only the server down says so '
        'in $code', (tester) async {
      final l10n = lookupAppLocalizations(Locale(code));
      final context = await contextIn(tester, code);
      expect(
        context.localizeFailure(const NetworkFailure('', serverDown: true)),
        l10n.serverUnreachable,
      );
      expect(
        context.localizeFailure(const NetworkFailure('')),
        l10n.noConnection,
      );
      expect(l10n.serverUnreachable, isNot(l10n.noConnection));
    });
  }

  test('the plural forms read right', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(ar.rateLimitedSeconds(30), endsWith('بعد 30 ثانية'));
    expect(ar.rateLimitedSeconds(5), endsWith('بعد 5 ثوانٍ'));
    expect(ar.rateLimitedMinutes(1), endsWith('بعد دقيقة واحدة'));
    expect(ar.rateLimitedMinutes(2), endsWith('بعد دقيقتين'));
    expect(ar.rateLimitedMinutes(5), endsWith('بعد 5 دقائق'));
    expect(en.rateLimitedSeconds(1), contains('in 1 second.'));
    expect(en.rateLimitedMinutes(5), contains('in 5 minutes.'));
  });

  testWidgets('showFailure shows nothing for a cancelled call', (tester) async {
    final context = await contextIn(tester, 'en');
    context.showFailure(const CancelledFailure());
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    context.showFailure(const TimeoutFailure());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.text(lookupAppLocalizations(const Locale('en')).timeoutError),
      findsOneWidget,
    );
    AppMessenger.key.currentState?.clearSnackBars();
    await tester.pumpAndSettle();
  });
}
