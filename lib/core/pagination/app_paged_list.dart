import 'package:app/core/errors/failures.dart';
import 'package:app/core/messaging/failure_messenger.dart';
import 'package:app/core/messaging/snackbar.dart';
import 'package:app/core/pagination/pagination_controller.dart';
import 'package:app/core/pagination/paging_list_delegate.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/core/widgets/state_ui/offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

/// The one way a screen shows a paged list: built lazily as it scrolls, with
/// pull-to-refresh that keeps the rows until the new first page arrives.
///
/// ```dart
/// AppPagedList<ItemEntity>(
///   controller: controller,               // usePagingControllerEither(...)
///   padding: padding,                     // from ContentBox
///   itemBuilder: (context, item, index) => ItemTile(item),
///   skeletonRow: (context) => ItemTile(ItemEntity.placeholder()),
///   empty: (context) => EmptyState(title: context.l10n.noItemsYet),
/// )
/// ```
///
/// States: [PagingListDelegateX.defaultListDelegate]. A failed pull keeps the
/// rows and shows the failure once as a snackbar. When the connection comes
/// back ([OfflineBanner]), a page that failed for the connection loads again
/// by itself.
class AppPagedList<T> extends StatelessWidget {
  const AppPagedList({
    super.key,
    required this.controller,
    required this.itemBuilder,
    this.skeletonRow,
    this.skeletonCount = defaultSkeletonRows,
    this.separatorBuilder,
    this.empty,
    this.errorTitle,
    this.padding,
    this.canRefresh = true,
  });

  final AppPagingController<T> controller;
  final ItemWidgetBuilder<T> itemBuilder;

  /// The screen's real row over placeholder data, drawn as bones while the
  /// first page loads; a generic row when null.
  final WidgetBuilder? skeletonRow;
  final int skeletonCount;

  /// Between rows (also between skeleton rows).
  final IndexedWidgetBuilder? separatorBuilder;

  /// The screen's empty state, never with Retry; "No items found" when null.
  final EmptyState Function(BuildContext context)? empty;

  /// The first-page error's text; the failure's own message when null.
  final String? errorTitle;

  final EdgeInsetsGeometry? padding;

  /// Whether pull-to-refresh is on.
  final bool canRefresh;

  Future<void> _pull(BuildContext context) async {
    try {
      await controller.pullToRefresh();
    } on PageLoadError catch (e) {
      if (!context.mounted) return;
      final cause = e.cause;
      if (cause is Failure) {
        context.showFailure(cause);
      } else {
        AppMessenger.show(
          context.l10n.defaultErrorMessage,
          type: MessageType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ReloadWhenOnline(controller: controller, child: _list(context));
  }

  Widget _list(BuildContext context) {
    return PagingListener(
      controller: controller,
      builder: (context, state, fetchNextPage) {
        final delegate = controller.defaultListDelegate(
          context: context,
          itemBuilder: itemBuilder,
          skeletonRow: skeletonRow,
          skeletonCount: skeletonCount,
          skeletonSeparator: separatorBuilder?.call(context, 0),
          empty: empty,
          errorTitle: errorTitle,
        );
        const physics = AlwaysScrollableScrollPhysics();
        final Widget list = separatorBuilder == null
            ? PagedListView<int, T>(
                state: state,
                fetchNextPage: fetchNextPage,
                builderDelegate: delegate,
                padding: padding,
                physics: physics,
              )
            : PagedListView<int, T>.separated(
                state: state,
                fetchNextPage: fetchNextPage,
                builderDelegate: delegate,
                separatorBuilder: separatorBuilder!,
                padding: padding,
                physics: physics,
              );
        if (!canRefresh) return list;
        return RefreshIndicator(onRefresh: () => _pull(context), child: list);
      },
    );
  }
}

/// Loads a page again once the connection is back, when it failed for the
/// connection: the first page from the start, a later one where it stopped.
class _ReloadWhenOnline extends StatefulWidget {
  const _ReloadWhenOnline({required this.controller, required this.child});

  final PagingController<int, Object?> controller;
  final Widget child;

  @override
  State<_ReloadWhenOnline> createState() => _ReloadWhenOnlineState();
}

class _ReloadWhenOnlineState extends State<_ReloadWhenOnline> {
  bool? _offline;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final offline = OfflineBanner.offlineOf(context);
    final backOnline = _offline == true && offline == false;
    _offline = offline;
    if (!backOnline) return;
    final state = widget.controller.value;
    final error = state.error;
    final cause = error is PageLoadError ? error.cause : error;
    if (cause is! NetworkFailure && cause is! TimeoutFailure) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (state.pages.any((page) => page.isNotEmpty)) {
        widget.controller.fetchNextPage();
      } else {
        widget.controller.refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
