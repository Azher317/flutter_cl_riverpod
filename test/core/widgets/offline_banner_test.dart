// Rules for being offline (lib/core/widgets/state_ui/offline_banner.dart,
// app_async_view.dart, app_paged_list.dart): a slim "No internet connection"
// bar shows while offline and goes when back online, is announced to screen
// readers once, doesn't fade under reduced motion; when the connection comes
// back, a load that failed because of it (or data from the cache) loads again
// by itself, and a load that failed for another reason (a 4xx) does not.
import 'package:app/core/errors/failures.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/network/paginated.dart';
import 'package:app/core/pagination/paging_lib.dart';
import 'package:app/core/usecase/cached.dart';
import 'package:app/core/utils/either.dart';
import 'package:app/core/widgets/state_ui/app_async_view.dart';
import 'package:app/core/widgets/state_ui/default_error_widget.dart';
import 'package:app/core/widgets/state_ui/last_updated_label.dart';
import 'package:app/core/widgets/state_ui/offline_banner.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

final _en = lookupAppLocalizations(const Locale('en'));

/// Flips [OfflineBanner.offline] from the test.
class _Switch {
  late StateSetter _set;
  bool offline = false;

  Widget wrap(Widget child) => StatefulBuilder(
    builder: (context, setState) {
      _set = setState;
      return OfflineBanner(offline: offline, child: child);
    },
  );

  Future<void> to(WidgetTester tester, {required bool offline}) async {
    _set(() => this.offline = offline);
    await tester.pump();
    await tester.pump();
  }
}

/// The status bar's height, so the test can see the screen below loses it.
class _TopPadding extends StatelessWidget {
  const _TopPadding();

  @override
  Widget build(BuildContext context) =>
      Text('top ${MediaQuery.paddingOf(context).top.round()}');
}

void main() {
  group('OfflineBanner', () {
    Future<_Switch> pumpBanner(
      WidgetTester tester, {
      bool offline = false,
      bool reduceMotion = false,
    }) async {
      final s = _Switch()..offline = offline;
      await pumpApp(
        tester,
        // A status bar 40 high, keeping the rest (reduced motion).
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(padding: const EdgeInsets.only(top: 40)),
            child: s.wrap(const _TopPadding()),
          ),
        ),
        locale: const Locale('en'),
        disableAnimations: reduceMotion,
      );
      return s;
    }

    testWidgets('shown while offline, gone when back online; the screen '
        'below gives up the status-bar padding the bar covers', (tester) async {
      final s = await pumpBanner(tester);
      expect(find.text(_en.offlineBanner), findsNothing);
      expect(find.text('top 40'), findsOneWidget);

      await s.to(tester, offline: true);
      expect(find.text(_en.offlineBanner), findsOneWidget);
      expect(find.text('top 0'), findsOneWidget);

      await s.to(tester, offline: false);
      expect(find.text(_en.offlineBanner), findsNothing);
      expect(find.text('top 40'), findsOneWidget);
    });

    // Rule: the bar says "No internet connection" only when the internet
    // itself fails; when only our server can't be reached it says so
    // (run 6, part 0).
    testWidgets('only the server down: the bar says the server can\'t be '
        'reached, not "no internet"', (tester) async {
      await pumpApp(
        tester,
        const OfflineBanner(offline: true, serverDown: true, child: SizedBox()),
        locale: const Locale('en'),
      );
      expect(find.text(_en.serverUnreachableBanner), findsOneWidget);
      expect(find.text(_en.offlineBanner), findsNothing);
    });

    testWidgets('no internet either: the bar keeps "No internet connection"', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const OfflineBanner(offline: true, child: SizedBox()),
        locale: const Locale('en'),
      );
      expect(find.text(_en.offlineBanner), findsOneWidget);
      expect(find.text(_en.serverUnreachableBanner), findsNothing);
    });

    // Rule: Retry on a no-connection error checks the server once before it
    // reloads, so a connection that is back counts at once; another error's
    // Retry checks nothing (run 6, part 0).
    for (final (name, failure, checks) in [
      ('a no-connection error', const NetworkFailure(''), 1),
      ('a server error', const ServerFailure(''), 0),
    ]) {
      testWidgets('Retry on $name: $checks server check(s) first', (
        tester,
      ) async {
        final log = <String>[];
        await pumpApp(
          tester,
          OfflineBanner(
            offline: true,
            onRecheck: () async {
              log.add('recheck');
              return true;
            },
            child: DefaultErrorWidget(
              failure,
              StackTrace.empty,
              onRetry: () => log.add('retry'),
            ),
          ),
          locale: const Locale('en'),
        );
        await tester.tap(find.text(_en.retry));
        await tester.pump();
        expect(log, [...List.filled(checks, 'recheck'), 'retry']);
      });
    }

    testWidgets('announced to screen readers once each time it appears', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final s = await pumpBanner(tester);
      await s.to(tester, offline: true);
      // Rebuilds while still offline say nothing more.
      await s.to(tester, offline: true);
      await tester.pump(const Duration(seconds: 1));
      var said = tester.takeAnnouncements().map((a) => a.message);
      expect(said.where((m) => m == _en.offlineBanner), hasLength(1));

      await s.to(tester, offline: false);
      said = tester.takeAnnouncements().map((a) => a.message);
      expect(said, isEmpty);
      semantics.dispose();
    });

    testWidgets('fades its text in, but not under reduced motion', (
      tester,
    ) async {
      double opacity() => tester
          .widget<Opacity>(
            find.ancestor(
              of: find.text(_en.offlineBanner),
              matching: find.byType(Opacity),
            ),
          )
          .opacity;

      var s = await pumpBanner(tester);
      await s.to(tester, offline: true);
      expect(opacity(), lessThan(1));

      s = await pumpBanner(tester, reduceMotion: true);
      await s.to(tester, offline: true);
      expect(
        find.ancestor(
          of: find.text(_en.offlineBanner),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });
  });

  group('back online', () {
    /// An AppAsyncView whose value the test sets; counts onRetry.
    Future<({_Switch s, List<int> retries})> pumpView(
      WidgetTester tester,
      AsyncValue<Object> value,
    ) async {
      final s = _Switch()..offline = true;
      final retries = <int>[];
      await pumpApp(
        tester,
        s.wrap(
          AppAsyncView<Object>(
            value: value,
            skeleton: (_) => const Text('bones'),
            data: (_, data) => Text('$data'),
            onRetry: () => retries.add(1),
          ),
        ),
        locale: const Locale('en'),
      );
      return (s: s, retries: retries);
    }

    for (final failure in const <Failure>[
      NetworkFailure(''),
      TimeoutFailure(),
    ]) {
      testWidgets('a load that failed with ${failure.runtimeType} loads '
          'again by itself', (tester) async {
        final (:s, :retries) = await pumpView(
          tester,
          AsyncError<Object>(failure, StackTrace.empty),
        );
        expect(find.byType(DefaultErrorWidget), findsOneWidget);
        await s.to(tester, offline: false);
        expect(retries, hasLength(1));
      });
    }

    testWidgets('cached data loads again by itself', (tester) async {
      final (:s, :retries) = await pumpView(
        tester,
        AsyncData<Object>(Cached('rows', savedAt: clock.now())),
      );
      await s.to(tester, offline: false);
      expect(retries, hasLength(1));
    });

    testWidgets('a 4xx does not load again by itself', (tester) async {
      final (:s, :retries) = await pumpView(
        tester,
        const AsyncError<Object>(NotFoundFailure(''), StackTrace.empty),
      );
      await s.to(tester, offline: false);
      expect(retries, isEmpty);
    });

    testWidgets('fresh data does not load again', (tester) async {
      final (:s, :retries) = await pumpView(
        tester,
        const AsyncData<Object>(Cached('rows')),
      );
      await s.to(tester, offline: false);
      expect(retries, isEmpty);
    });

    testWidgets('a paged list whose first page failed for the connection '
        'loads again by itself', (tester) async {
      final s = _Switch()..offline = true;
      var calls = 0;
      await pumpApp(
        tester,
        s.wrap(
          HookBuilder(
            builder: (context) {
              final controller = usePagingControllerEither<String>(
                listen: (page, _) async {
                  calls++;
                  return calls == 1
                      ? const Left(NetworkFailure(''))
                      : Right(_Page(const ['Basra']));
                },
              );
              return AppPagedList<String>(
                controller: controller,
                itemBuilder: (_, item, _) => Text(item),
              );
            },
          ),
        ),
        locale: const Locale('en'),
        size: const Size(400, 800),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, 1);
      expect(find.text('Basra'), findsNothing);

      await s.to(tester, offline: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, 2);
      expect(find.text('Basra'), findsOneWidget);
    });
  });

  testWidgets('cached data shows with "updated X ago" from its save time, '
      'and no error', (tester) async {
    final savedAt = DateTime(2026, 12, 19, 10);
    await withClock(Clock.fixed(DateTime(2026, 12, 19, 10, 5)), () async {
      await pumpApp(
        tester,
        AppAsyncView<Cached<String>>(
          value: AsyncData(Cached('rows', savedAt: savedAt)),
          skeleton: (_) => const Text('bones'),
          data: (_, c) => Text(c.data),
          onRetry: () {},
        ),
        locale: const Locale('en'),
      );
      expect(find.text('rows'), findsOneWidget);
      expect(find.byType(LastUpdatedLabel), findsOneWidget);
      expect(find.text(_en.updatedAgo(_en.timeAgoMinutes(5))), findsOneWidget);
      expect(find.byType(DefaultErrorWidget), findsNothing);
    });
  });
}

class _Page implements Paginated<String> {
  _Page(this.result);

  @override
  final List<String> result;

  @override
  int get total => result.length;
}
