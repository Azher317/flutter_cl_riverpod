@Tags(['screenshot'])
library;

import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/network/paginated.dart';
import 'package:app/core/pagination/paging_lib.dart';
import 'package:app/core/utils/either.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/app_list_tile.dart';
import 'package:app/core/widgets/overlay/custom_dialog.dart';
import 'package:app/core/widgets/state_ui/app_async_view.dart';
import 'package:app/core/widgets/state_ui/default_error_widget.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/features/auth/presentation/screens/login_screen.dart'; // new_app:sign-in
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../helpers/render_screen.dart';

/// The shared states every list screen falls back to (error, empty), the
/// form dialog and the sign-in screen, to `build/screens/shared-<what>-<theme>.png`;
/// and AppAsyncView's states (error, empty, data with a failed refresh,
/// loading) in Arabic and English, to
/// `build/screens/shared-async-<state>-<lang>-<theme>.png`; and AppPagedList's
/// (first-load, error, next-page-error, empty, end) to
/// `build/screens/shared-paged-<state>-<lang>-<theme>.png`.
/// Run after changing one of them:
/// `flutter test --tags screenshot --run-skipped test/screens/shared_states_screenshot_test.dart`
void main() {
  setUpAll(loadScreenFonts);

  final controller = PagingController<int, int>(
    getNextPageKey: (state) => state.nextIntPageKey,
    fetchPage: (_) => const [],
  );
  tearDownAll(controller.dispose);

  final views = <String, Widget>{
    'error': Scaffold(
      body: DefaultErrorWidget(Exception(), StackTrace.empty, onRetry: () {}),
    ),
    'empty': Scaffold(
      body: Builder(
        builder: (context) => controller
            .defaultListDelegate(
              context: context,
              itemBuilder: (_, _, _) => const SizedBox(),
            )
            .noItemsFoundIndicatorBuilder!(context),
      ),
    ),
    'dialog': Scaffold(
      body: Center(
        child: CustomDialog(
          titleText: 'Title',
          isLoading: false,
          onAdd: () {},
          children: const [Text('Content')],
        ),
      ),
    ),
    'login': const LoginScreen(), // new_app:sign-in
  };

  for (final MapEntry(key: name, value: view) in views.entries) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('$name, ${mode.name}', (tester) async {
        final file = await renderScreen(
          tester,
          screen: 'shared-$name',
          state: mode.name,
          child: view,
          themeMode: mode,
          wait: const Duration(milliseconds: 500),
        );
        expect(file.existsSync(), isTrue);
      });
    }
  }

  for (final state in ['error', 'empty', 'refresh-failed', 'loading']) {
    for (final lang in ['ar', 'en']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('async $state, $lang, ${mode.name}', (tester) async {
          final file = await renderScreen(
            tester,
            screen: 'shared-async',
            state: '$state-$lang-${mode.name}',
            child: _AsyncScreen(state),
            locale: Locale(lang),
            themeMode: mode,
            // Past the 300 ms delay, so the skeleton shows.
            wait: const Duration(milliseconds: 600),
          );
          expect(file.existsSync(), isTrue);
        });
      }
    }
  }

  for (final state in [
    'first-load',
    'error',
    'next-page-error',
    'empty',
    'end',
  ]) {
    for (final lang in ['ar', 'en']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('paged $state, $lang, ${mode.name}', (tester) async {
          final file = await renderScreen(
            tester,
            screen: 'shared-paged',
            state: '$state-$lang-${mode.name}',
            child: _PagedScreen(state),
            locale: Locale(lang),
            themeMode: mode,
            wait: const Duration(milliseconds: 600),
          );
          expect(file.existsSync(), isTrue);
        });
      }
    }
  }
}

class _Page implements Paginated<String> {
  _Page(this.result, this.total);

  @override
  final List<String> result;

  @override
  final int total;
}

/// A paged list screen in one of AppPagedList's states. 'next-page-error'
/// loads a page of rows, then fails the next; 'end' loads them all.
class _PagedScreen extends HookWidget {
  const _PagedScreen(this.state);

  final String state;

  @override
  Widget build(BuildContext context) {
    final controller = usePagingControllerEither<String>(
      listen: (page, _) {
        Future<Either<Failure, Paginated<String>>> rows(int total) =>
            Future.value(Right(_Page(_rows, total)));
        Future<Either<Failure, Paginated<String>>> fail(Failure f) =>
            Future.value(Left(f));
        return switch (state) {
          'first-load' =>
            Completer<Either<Failure, Paginated<String>>>().future,
          'error' => fail(const NetworkFailure('')),
          'empty' => Future.value(Right(_Page(const [], 0))),
          'next-page-error' when page > 1 => fail(const ServerFailure('')),
          'end' => rows(_rows.length),
          _ => rows(_rows.length * 2),
        };
      },
    );
    Widget row(String name) =>
        AppListTile(title: Text(name), subtitle: const Text('12 items'));
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.appName)),
      body: AppPagedList<String>(
        controller: controller,
        itemBuilder: (_, name, _) => row(name),
        skeletonRow: (_) => row(_rows.first),
        separatorBuilder: (_, _) => const Divider(height: 1),
      ),
    );
  }
}

const _rows = [
  'Northern branch',
  'Old city market',
  'Airport road',
  'University',
];

/// A list screen in one of AppAsyncView's states. 'refresh-failed' loads
/// the rows, then refreshes and fails, so the rows stay under the snackbar.
class _AsyncScreen extends ConsumerStatefulWidget {
  const _AsyncScreen(this.state);

  final String state;

  @override
  ConsumerState<_AsyncScreen> createState() => _AsyncScreenState();
}

class _AsyncScreenState extends ConsumerState<_AsyncScreen> {
  var _loads = 0;
  var _refreshed = false;

  late final _items = FutureProvider<List<String>>(retry: (_, _) => null, (
    ref,
  ) {
    _loads++;
    return switch (widget.state) {
      'error' => Future.error(const NetworkFailure('')),
      'empty' => Future.value(const []),
      'loading' => Completer<List<String>>().future,
      _ when _loads > 1 => Future.error(const ServerFailure('')),
      _ => Future.value(_rows),
    };
  });

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(_items);
    if (widget.state == 'refresh-failed' && value.hasValue && !_refreshed) {
      _refreshed = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.invalidate(_items),
      );
    }
    Widget list(List<String> rows) => ListView(
      children: [
        for (final row in rows)
          ListTile(title: Text(row), subtitle: const Text('12 items')),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.appName)),
      body: AppAsyncView<List<String>>(
        value: value,
        skeleton: (_) => list(_rows),
        data: (_, rows) => list(rows),
        isEmpty: (rows) => rows.isEmpty,
        empty: (context) => EmptyState(title: context.l10n.noItemsFoundError),
        onRetry: () => ref.invalidate(_items),
        onRefresh: () => ref.refresh(_items.future),
      ),
    );
  }
}
