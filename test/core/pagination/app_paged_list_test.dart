// What a paged list shows in each state (.claude/rules/pagination.md):
// a pull keeps the rows until the new first page arrives; the first page
// loads as the screen's skeleton, fails with the failure's own message +
// Retry, and is empty without Retry; a next page fails as one inline row and
// the rows stay; the end of the list says so.
import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/network/paginated.dart';
import 'package:app/core/pagination/paging_lib.dart';
import 'package:app/core/utils/either.dart';
import 'package:app/core/widgets/state_ui/app_skeleton.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

class _Page implements Paginated<String> {
  _Page(this.result, this.total);

  @override
  final List<String> result;

  @override
  final int total;
}

/// Answers each page request with the next queued answer, or waits on a
/// completer the test finishes.
class _Server {
  final requests = <int>[];
  final _answers = <Completer<Either<Failure, Paginated<String>>>>[];

  Completer<Either<Failure, Paginated<String>>> get last => _answers.last;

  Future<Either<Failure, Paginated<String>>> call(int page) {
    requests.add(page);
    final c = Completer<Either<Failure, Paginated<String>>>();
    _answers.add(c);
    return c.future;
  }

  void answer(List<String> rows, int total) =>
      last.complete(Right(_Page(rows, total)));

  void fail(Failure failure) => last.complete(Left(failure));
}

final _l10n = lookupAppLocalizations(appDefaultLocale);

Future<AppPagingController<String>> _pumpList(
  WidgetTester tester,
  _Server server, {
  bool messenger = false,
}) async {
  late AppPagingController<String> controller;
  await pumpApp(
    tester,
    HookBuilder(
      builder: (context) {
        controller = usePagingControllerEither<String>(
          listen: (page, _) => server(page),
        );
        return AppPagedList<String>(
          controller: controller,
          itemBuilder: (context, item, _) =>
              SizedBox(height: 60, child: Text(item)),
          skeletonRow: (_) => const SizedBox(height: 60, child: Text('row')),
          empty: (context) => const EmptyState(title: 'Nothing here'),
        );
      },
    ),
    size: const Size(400, 800),
    messenger: messenger,
  );
  return controller;
}

void main() {
  testWidgets('pull-to-refresh keeps the rows until page 1 arrives, then '
      'swaps them', (tester) async {
    final server = _Server();
    final c = await _pumpList(tester, server);
    server.answer(['old 1', 'old 2'], 2);
    await _settle(tester);

    final pull = c.pullToRefresh();
    await tester.pump();
    expect(find.text('old 1'), findsOneWidget, reason: 'kept while loading');
    expect(find.byType(AppSkeleton), findsNothing);

    server.answer(['new 1'], 1);
    await pull;
    await _settle(tester);
    expect(find.text('old 1'), findsNothing);
    expect(find.text('new 1'), findsOneWidget);
    expect(server.requests, [1, 1]);
  });

  testWidgets('a failed pull keeps the rows and shows the failure once', (
    tester,
  ) async {
    final server = _Server();
    await _pumpList(tester, server, messenger: true);
    server.answer(['old 1'], 1);
    await _settle(tester);

    await tester.fling(find.text('old 1'), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    server.fail(const NetworkFailure(''));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('old 1'), findsOneWidget);
    expect(find.text(_l10n.noConnection), findsOneWidget);
    AppMessenger.key.currentState?.clearSnackBars();
    await _settle(tester);
  });

  testWidgets('the first page loads as the screen\'s skeleton, no spinner', (
    tester,
  ) async {
    final server = _Server();
    await _pumpList(tester, server);
    await tester.pump();

    expect(find.byType(AppSkeleton), findsOneWidget);
    expect(find.text('row'), findsNWidgets(defaultSkeletonRows));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    server.answer([], 0);
    await _settle(tester);
  });

  testWidgets('a failed first page shows the failure\'s own message + Retry, '
      'and Retry loads it', (tester) async {
    final server = _Server();
    await _pumpList(tester, server);
    server.fail(const NetworkFailure(''));
    await _settle(tester);

    expect(find.text(_l10n.noConnection), findsOneWidget);
    await tester.tap(find.text(_l10n.retry));
    await tester.pump();
    server.answer(['a'], 1);
    await _settle(tester);
    expect(find.text('a'), findsOneWidget);
  });

  testWidgets('an empty first page shows the empty state with no Retry', (
    tester,
  ) async {
    final server = _Server();
    await _pumpList(tester, server);
    server.answer([], 0);
    await _settle(tester);

    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text(_l10n.retry), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('a failed next page is one row with the message + Retry; the '
      'rows stay', (tester) async {
    final server = _Server();
    await _pumpList(tester, server);
    server.answer(['a', 'b'], 3);
    await _settle(tester);
    // The list asks for page 2 by itself (its end is on screen).
    expect(server.requests, [1, 2]);
    server.fail(const ServerFailure(''));
    await _settle(tester);

    expect(find.text('a'), findsOneWidget);
    expect(find.text('b'), findsOneWidget);
    expect(find.text(_l10n.serverError), findsOneWidget);
    final retry = find.widgetWithText(TextButton, _l10n.retry);
    expect(tester.getSize(retry).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(retry).width, greaterThanOrEqualTo(48));

    await tester.tap(retry);
    await tester.pump();
    server.answer(['c'], 3);
    await _settle(tester);
    expect(find.text('c'), findsOneWidget);
    expect(find.text(_l10n.serverError), findsNothing);
  });

  testWidgets('the last page ends with a short "that\'s everything" line', (
    tester,
  ) async {
    final server = _Server();
    await _pumpList(tester, server);
    server.answer(['a', 'b'], 2);
    await _settle(tester);

    expect(find.text(_l10n.listEnd), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('rows are built lazily: a long page builds only what is on '
      'screen', (tester) async {
    final server = _Server();
    await _pumpList(tester, server);
    server.answer([for (var i = 0; i < 200; i++) 'row $i'], 200);
    await _settle(tester);

    expect(find.text('row 0'), findsOneWidget);
    expect(find.text('row 199', skipOffstage: false), findsNothing);
  });
}

/// Lets the answer land and the list's 300 ms transitions end (spinners and
/// the shimmer never settle, so no pumpAndSettle).
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
