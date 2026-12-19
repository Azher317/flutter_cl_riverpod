import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/network/paginated.dart';
import 'package:app/core/pagination/paging_lib.dart';
import 'package:app/core/utils/either.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/app_list_tile.dart';
import 'package:app/core/widgets/state_ui/app_async_view.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// List screens held in one state of the shared state widgets, for the state
/// matrix test and the screenshot renders.

/// [AsyncStateScreen]'s states.
const asyncStates = ['loading', 'data', 'empty', 'error', 'refresh-failed'];

/// [PagedStateScreen]'s states.
const pagedStates = ['first-load', 'error', 'next-page-error', 'empty', 'end'];

class _Page implements Paginated<String> {
  _Page(this.result, this.total);

  @override
  final List<String> result;

  @override
  final int total;
}

/// A paged list screen in one of AppPagedList's states. 'next-page-error'
/// loads a page of rows, then fails the next; 'end' loads them all.
class PagedStateScreen extends HookWidget {
  const PagedStateScreen(this.state, {super.key});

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
class AsyncStateScreen extends ConsumerStatefulWidget {
  const AsyncStateScreen(this.state, {super.key});

  final String state;

  @override
  ConsumerState<AsyncStateScreen> createState() => _AsyncStateScreenState();
}

class _AsyncStateScreenState extends ConsumerState<AsyncStateScreen> {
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
