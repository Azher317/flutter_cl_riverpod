// Rules of the paging hooks (.claude/rules/pagination.md): the last page is
// decided from the rows the server actually returned, never an assumed page
// size; a failed page (a thrown error or a Left) lands on the controller's
// error and the list can retry; a refresh while a page is loading starts a
// fresh list that the stale answer does not close.
import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/network/paginated.dart';
import 'package:app/core/pagination/pagination_controller.dart';
import 'package:app/core/usecase/cancellation.dart';
import 'package:app/core/utils/either.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

class _Page implements Paginated<int> {
  _Page(this.result, this.total);

  @override
  final List<int> result;

  @override
  final int total;
}

Future<AppPagingController<int>> _pumpHook(
  WidgetTester tester,
  AppPagingController<int> Function() use,
) async {
  late AppPagingController<int> controller;
  await tester.pumpWidget(
    HookBuilder(
      builder: (context) {
        controller = use();
        return const SizedBox();
      },
    ),
  );
  return controller;
}

Future<void> _loadNext(
  WidgetTester tester,
  PagingController<int, int> c,
) async {
  c.fetchNextPage();
  await tester.pump();
}

void main() {
  testWidgets('a full page keeps the list open, reaching the total closes it', (
    tester,
  ) async {
    final asked = <int>[];
    final c = await _pumpHook(
      tester,
      () => usePagingController<int>(
        listen: (page, _) async {
          asked.add(page);
          return page == 1 ? _Page([1, 2], 3) : _Page([3], 3);
        },
      ),
    );

    await _loadNext(tester, c);
    expect(c.value.items, [1, 2]);
    expect(c.value.hasNextPage, isTrue);

    await _loadNext(tester, c);
    expect(c.value.items, [1, 2, 3]);
    expect(c.value.hasNextPage, isFalse);
    expect(asked, [1, 2]);
  });

  testWidgets('an empty page closes the list even below the total', (
    tester,
  ) async {
    final c = await _pumpHook(
      tester,
      () => usePagingController<int>(listen: (_, _) async => _Page([], 10)),
    );

    await _loadNext(tester, c);
    expect(c.value.items, isEmpty);
    expect(c.value.hasNextPage, isFalse);
  });

  testWidgets('a Left lands on the error and the next try loads the page', (
    tester,
  ) async {
    const failure = NetworkFailure('offline');
    var fail = true;
    final c = await _pumpHook(
      tester,
      () => usePagingControllerEither<int>(
        listen: (_, _) async => fail
            ? const Left(failure)
            : Right<Failure, Paginated<int>>(_Page([7], 1)),
      ),
    );

    await _loadNext(tester, c);
    expect(c.value.error, isA<PageLoadError>());
    expect((c.value.error! as PageLoadError).cause, failure);
    expect(c.value.items, isEmpty);
    expect(c.value.hasNextPage, isTrue);

    fail = false;
    await _loadNext(tester, c);
    expect(c.value.error, isNull);
    expect(c.value.items, [7]);
  });

  testWidgets('a thrown error lands on the error, not as an uncaught error', (
    tester,
  ) async {
    final c = await _pumpHook(
      tester,
      () => usePagingController<int>(
        listen: (_, _) async => throw StateError('bad page'),
      ),
    );

    await _loadNext(tester, c);
    expect((c.value.error! as PageLoadError).cause, isA<StateError>());
    expect(tester.takeException(), isNull);
  });

  testWidgets('a refresh mid-request is not closed by the stale last page', (
    tester,
  ) async {
    final answer = Completer<Paginated<int>>();
    var calls = 0;
    final c = await _pumpHook(
      tester,
      () => usePagingController<int>(
        listen: (_, _) {
          calls++;
          return calls == 1 ? answer.future : Future.value(_Page([1], 5));
        },
      ),
    );

    c.fetchNextPage();
    c.refresh();
    answer.complete(_Page([], 0));
    await tester.pump();
    expect(c.value.pages, isEmpty);
    expect(c.value.hasNextPage, isTrue);

    await _loadNext(tester, c);
    expect(c.value.items, [1]);
    expect(c.value.hasNextPage, isTrue);
  });

  testWidgets('a reset cancels the request still running', (tester) async {
    final tokens = <Cancellation>[];
    final c = await _pumpHook(
      tester,
      () => usePagingController<int>(
        listen: (_, token) {
          tokens.add(token);
          return Completer<Paginated<int>>().future;
        },
      ),
    );

    c.fetchNextPage();
    c.refresh();
    expect(tokens.single.isCancelled, isTrue);

    c.fetchNextPage();
    unawaited(c.pullToRefresh());
    expect(tokens[1].isCancelled, isTrue);
    expect(tokens[2].isCancelled, isFalse);
  });

  testWidgets('a pull on an empty or failed list becomes the first-page '
      'error when it fails', (tester) async {
    final c = await _pumpHook(
      tester,
      () => usePagingController<int>(
        listen: (_, _) async => throw StateError('down'),
      ),
    );

    await c.pullToRefresh();
    expect((c.value.error! as PageLoadError).cause, isA<StateError>());
    expect(c.value.items, isEmpty);
  });
}
