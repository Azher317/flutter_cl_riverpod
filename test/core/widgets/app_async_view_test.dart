import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/observability/error_reporter.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/state_ui/app_async_view.dart';
import 'package:app/core/widgets/state_ui/app_skeleton.dart';
import 'package:app/core/widgets/state_ui/default_error_widget.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/core/widgets/state_ui/last_updated_label.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _ms = Duration(milliseconds: 1);

/// Every load waits on a completer the test answers by hand.
class _Source {
  final loads = <Completer<List<String>>>[];

  Future<List<String>> next() {
    final load = Completer<List<String>>();
    loads.add(load);
    return load.future;
  }

  void answer(List<String> items) => loads.last.complete(items);
  void fail(Object error) => loads.last.completeError(error);
}

class _Filter extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

class _FakeReporter implements ErrorReporter {
  final errors = <Object>[];

  @override
  void recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) => errors.add(error);

  @override
  void log(String message) {}
}

/// One screen with an [AppAsyncView] over a provider fed by [source].
class _Harness {
  _Harness(this.tester, this.source);

  final WidgetTester tester;
  final _Source source;
  final filter = NotifierProvider<_Filter, int>(_Filter.new);
  late final items = FutureProvider<List<String>>((ref) {
    ref.watch(filter);
    return source.next();
  });
  late StateSetter _rebuild;

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(Consumer)));
  AppLocalizations get l10n => tester.element(find.byType(Scaffold)).l10n;

  Future<void> pump({
    bool pullable = false,
    bool reduceMotion = false,
    Duration? Function(int, Object)? retry,
  }) => pumpApp(
    tester,
    ProviderScope(
      retry: retry ?? (_, _) => null,
      child: StatefulBuilder(
        builder: (context, setState) {
          _rebuild = setState;
          return Consumer(
            builder: (context, ref, _) => AppAsyncView<List<String>>(
              value: ref.watch(items),
              skeleton: (_) => const Text('bones'),
              data: (_, list) =>
                  ListView(children: [for (final item in list) Text(item)]),
              isEmpty: (list) => list.isEmpty,
              empty: (_) => const EmptyState(title: 'Nothing here'),
              onRetry: () => ref.invalidate(items),
              onRefresh: pullable ? () => ref.refresh(items.future) : null,
            ),
          );
        },
      ),
    ),
    locale: const Locale('en'),
    messenger: true,
    disableAnimations: reduceMotion,
  );

  /// Lets the provider take the answer and the screen redraw.
  Future<void> flush() async {
    await tester.pump();
    await tester.pump();
  }

  /// Rebuilds the screen with the same provider state.
  Future<void> rebuild() async {
    _rebuild(() {});
    await tester.pump();
  }

  /// Loads [items] at once and lets everything settle.
  Future<void> loaded(List<String> data) async {
    await pump();
    source.answer(data);
    await flush();
  }
}

Finder get _skeleton => find.byType(AppSkeleton);
Finder get _bar => find.byType(LinearProgressIndicator);

void main() {
  late _FakeReporter reporter;
  setUp(() => AppLogger.useReporter(reporter = _FakeReporter()));
  tearDown(() => AppLogger.useReporter(const NoopErrorReporter()));

  group('loading, no data', () {
    testWidgets('nothing for 0–299 ms, the skeleton at 300 ms', (tester) async {
      final h = _Harness(tester, _Source());
      await h.pump();
      expect(_skeleton, findsNothing);
      await tester.pump(const Duration(milliseconds: 299));
      expect(_skeleton, findsNothing);
      await tester.pump(_ms);
      expect(_skeleton, findsOneWidget);
    });

    testWidgets('a fast answer at 350 ms keeps the skeleton until 800 ms', (
      tester,
    ) async {
      final h = _Harness(tester, _Source());
      await h.pump();
      await tester.pump(const Duration(milliseconds: 350));
      h.source.answer(['a']);
      await h.flush();
      expect(_skeleton, findsOneWidget);
      expect(find.text('a'), findsNothing);
      await tester.pump(const Duration(milliseconds: 449));
      expect(_skeleton, findsOneWidget);
      await tester.pump(_ms);
      expect(_skeleton, findsNothing);
      expect(find.text('a'), findsOneWidget);
    });

    testWidgets('an answer before 300 ms shows no skeleton at all', (
      tester,
    ) async {
      final h = _Harness(tester, _Source());
      await h.pump();
      await tester.pump(const Duration(milliseconds: 200));
      h.source.answer(['a']);
      await h.flush();
      expect(find.text('a'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      expect(_skeleton, findsNothing);
    });

    testWidgets('at 5 s a "still loading" line, announced once', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness(tester, _Source());
      await h.pump();
      await tester.pump(const Duration(milliseconds: 4999));
      expect(find.text(h.l10n.stillLoading), findsNothing);
      await tester.pump(_ms);
      await tester.pump();
      expect(find.text(h.l10n.stillLoading), findsOneWidget);
      expect(_skeleton, findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await h.rebuild();
      final said = tester.takeAnnouncements().map((a) => a.message);
      expect(said.where((m) => m == h.l10n.stillLoading), hasLength(1));
      semantics.dispose();
    });

    testWidgets('while Riverpod retries a failed load: the skeleton, not '
        'the error', (tester) async {
      final h = _Harness(tester, _Source());
      await h.pump(
        retry: (count, _) => count < 3 ? const Duration(seconds: 1) : null,
      );
      await tester.pump(const Duration(milliseconds: 300));
      h.source.fail(const NetworkFailure(''));
      await h.flush();
      expect(_skeleton, findsOneWidget);
      expect(find.byType(DefaultErrorWidget), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expect(h.source.loads, hasLength(2));
      expect(_skeleton, findsOneWidget);
      h.source.answer(['a']);
      await h.flush();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('a'), findsOneWidget);
    });
  });

  testWidgets('data: the data builder', (tester) async {
    final h = _Harness(tester, _Source());
    await h.loaded(['a', 'b']);
    expect(find.text('a'), findsOneWidget);
    expect(find.text('b'), findsOneWidget);
    expect(_skeleton, findsNothing);
    expect(find.byType(EmptyState), findsNothing);
  });

  group('data, empty', () {
    testWidgets('the screen\'s empty state, announced once', (tester) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness(tester, _Source());
      await h.loaded([]);
      expect(find.text('Nothing here'), findsOneWidget);
      await h.rebuild();
      await h.rebuild();
      final said = tester.takeAnnouncements().map((a) => a.message);
      expect(said.where((m) => m == 'Nothing here'), hasLength(1));
      semantics.dispose();
    });

    testWidgets('never while loading or on error', (tester) async {
      final h = _Harness(tester, _Source());
      await h.loaded([]);
      h.container.read(h.filter.notifier).bump();
      await tester.pump();
      expect(find.byType(EmptyState), findsNothing, reason: 'reloading');
      h.source.fail(const ServerFailure(''));
      await h.flush();
      expect(find.byType(EmptyState), findsNothing, reason: 'refresh failed');
    });
  });

  testWidgets('pull-to-refresh: the data stays, only the refresh indicator '
      'moves', (tester) async {
    final h = _Harness(tester, _Source());
    await h.pump(pullable: true);
    h.source.answer(['a']);
    await h.flush();
    await tester.fling(find.text('a'), const Offset(0, 300), 1000);
    // Frame by frame, so the provider's refresh reaches the view in time for
    // a bar to show if one would.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(h.source.loads, hasLength(2), reason: 'the pull reloads');
    expect(find.text('a'), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    expect(_bar, findsNothing);
    expect(_skeleton, findsNothing);
    h.source.answer(['b']);
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
    expect(find.text('b'), findsOneWidget);
  });

  testWidgets('reloading (a watched value changed): the data stays, a thin '
      'bar after 300 ms', (tester) async {
    final h = _Harness(tester, _Source());
    await h.loaded(['a']);
    h.container.read(h.filter.notifier).bump();
    await tester.pump();
    expect(find.text('a'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 299));
    expect(_bar, findsNothing);
    await tester.pump(_ms);
    expect(_bar, findsOneWidget);
    expect(find.text('a'), findsOneWidget);
    expect(_skeleton, findsNothing);
    h.source.answer(['b']);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_bar, findsNothing);
    expect(find.text('b'), findsOneWidget);
  });

  testWidgets('reloading with reduced motion: the bar stands still', (
    tester,
  ) async {
    final h = _Harness(tester, _Source());
    await h.pump(reduceMotion: true);
    h.source.answer(['a']);
    await h.flush();
    h.container.read(h.filter.notifier).bump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<LinearProgressIndicator>(_bar).value, 1);
  });

  testWidgets('refresh failed: the data stays, one snackbar (still one after '
      'two rebuilds), "updated X ago"', (tester) async {
    final h = _Harness(tester, _Source());
    await h.loaded(['a']);
    await tester.pump(const Duration(minutes: 2));
    h.container.invalidate(h.items);
    await tester.pump();
    h.source.fail(const NetworkFailure(''));
    await h.flush();
    await tester.pump();
    expect(find.text('a'), findsOneWidget);
    expect(find.byType(DefaultErrorWidget), findsNothing);
    expect(find.text(h.l10n.noConnection), findsOneWidget);
    expect(find.byType(LastUpdatedLabel), findsOneWidget);
    expect(
      find.text(h.l10n.updatedAgo(h.l10n.timeAgoMinutes(2))),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 1));
    final first = tester.widget(find.byType(SnackBar));
    await h.rebuild();
    await h.rebuild();
    await tester.pump();
    expect(
      identical(tester.widget(find.byType(SnackBar)), first),
      isTrue,
      reason: 'a second showFailure would replace the snackbar',
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('a'), findsOneWidget);
  });

  group('error, no data', () {
    for (final (name, failure, message) in [
      (
        'offline',
        const NetworkFailure(''),
        (AppLocalizations l) => l.noConnection,
      ),
      (
        'server',
        const ServerFailure(''),
        (AppLocalizations l) => l.serverError,
      ),
    ]) {
      testWidgets('$name: its own message + Retry, announced once', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final h = _Harness(tester, _Source());
        await h.pump();
        h.source.fail(failure);
        await h.flush();
        final text = message(h.l10n);
        expect(find.text(text), findsOneWidget);
        expect(find.text(h.l10n.defaultErrorMessage), findsNothing);
        await h.rebuild();
        final said = tester.takeAnnouncements().map((a) => a.message);
        expect(said.where((m) => m == text), hasLength(1));
        await tester.tap(find.text(h.l10n.retry));
        await tester.pump();
        expect(h.source.loads, hasLength(2), reason: 'Retry loads again');
        semantics.dispose();
      });
    }
  });

  group('silent failure (cancelled): nothing new', () {
    testWidgets('with data', (tester) async {
      final h = _Harness(tester, _Source());
      await h.loaded(['a']);
      h.container.invalidate(h.items);
      await tester.pump();
      h.source.fail(const CancelledFailure());
      await h.flush();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('a'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(LastUpdatedLabel), findsNothing);
      expect(_bar, findsNothing);
    });

    testWidgets('without data: no error screen', (tester) async {
      final h = _Harness(tester, _Source());
      await h.pump();
      h.source.fail(const CancelledFailure());
      await h.flush();
      expect(find.byType(DefaultErrorWidget), findsNothing);
    });
  });

  testWidgets('an error that is not a Failure: the generic message + Retry, '
      'logged once', (tester) async {
    final h = _Harness(tester, _Source());
    await h.pump();
    final bug = StateError('bug');
    h.source.fail(bug);
    await h.flush();
    await h.rebuild();
    expect(find.text(h.l10n.defaultErrorMessage), findsOneWidget);
    expect(find.text(h.l10n.retry), findsOneWidget);
    expect(reporter.errors.where((e) => identical(e, bug)), hasLength(1));
  });
}
