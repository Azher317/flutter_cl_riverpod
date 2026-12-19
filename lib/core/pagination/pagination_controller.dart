import 'package:app/core/errors/exceptions.dart';
import 'package:app/core/errors/failures.dart';
import 'package:app/core/network/paginated.dart';
import 'package:app/core/observability/app_logger.dart';
import 'package:app/core/usecase/cancellation.dart';
import 'package:app/core/utils/either.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

/// Fetch a page, signalling failure by throwing. Pass [cancelToken] on to the
/// use case: it is cancelled when the list leaves the screen.
typedef PageChanged<T> = Future<Paginated<T>> Function(
  int pageKey,
  Cancellation cancelToken,
);

/// Fetch a page as the project-standard [Either] — the [Left] failure is
/// surfaced on the controller instead of being thrown. [cancelToken] as for
/// [PageChanged].
typedef PageChangedEither<T> = Future<Either<Failure, Paginated<T>>> Function(
  int pageKey,
  Cancellation cancelToken,
);

/// Loads the page for [pageKey] through [controller] and returns its rows.
typedef _PageRequestHandler<T> = Future<List<T>> Function(
  PagingController<int, T> controller,
  int pageKey,
  Cancellation cancelToken,
);

/// What a failed page leaves on `PagingState.error`: the [Failure] or the
/// thrown object that stopped it. An [Exception], so the controller keeps it
/// on the state (and the list shows its error indicator) instead of
/// rethrowing it.
class PageLoadError implements Exception {
  const PageLoadError(this.cause);

  final Object cause;

  @override
  String toString() => 'PageLoadError($cause)';
}

/// Creates a [PagingController] wired to a [PageChanged] fetch function that
/// throws on failure.
const usePagingController = _PagingControllerHookCreator();

/// Creates a [PagingController] wired to a [PageChangedEither] fetch function
/// that returns the project-standard [Either].
const usePagingControllerEither = _PagingControllerHookCreatorEither();

class _PagingControllerHookCreator {
  const _PagingControllerHookCreator();

  PagingController<int, ItemType> call<ItemType>({
    int page = firstPage,
    required PageChanged<ItemType> listen,
    List<Object?>? keys,
  }) {
    return use(
      _PagingControllerHook<ItemType>(
        page: page,
        onRequest: (controller, pageKey, cancelToken) =>
            controller.loadPageFrom(listen, pageKey, cancelToken: cancelToken),
        keys: keys,
      ),
    );
  }
}

class _PagingControllerHookCreatorEither {
  const _PagingControllerHookCreatorEither();

  PagingController<int, ItemType> call<ItemType>({
    int page = firstPage,
    required PageChangedEither<ItemType> listen,
    List<Object?>? keys,
  }) {
    return use(
      _PagingControllerHook<ItemType>(
        page: page,
        onRequest: (controller, pageKey, cancelToken) => controller
            .loadPageFromEither(listen, pageKey, cancelToken: cancelToken),
        keys: keys,
      ),
    );
  }
}

class _PagingControllerHook<ItemType>
    extends Hook<PagingController<int, ItemType>> {
  const _PagingControllerHook({
    required this.page,
    required this.onRequest,
    super.keys,
  });

  final int page;
  final _PageRequestHandler<ItemType> onRequest;

  @override
  _PagingControllerHookState<ItemType> createState() {
    return _PagingControllerHookState<ItemType>();
  }
}

class _PagingControllerHookState<ItemType>
    extends
        HookState<
          PagingController<int, ItemType>,
          _PagingControllerHook<ItemType>
        > {
  // Each page request goes through the `hook` getter, which always returns
  // the *current* hook, so the fetch closure (and any state it captures, e.g.
  // a search query) is read at request time, not frozen at construction.
  late final PagingController<int, ItemType> _controller =
      PagingController<int, ItemType>(
        getNextPageKey: (state) {
          final last = state.keys.lastOrNull;
          return last == null ? hook.page : last + 1;
        },
        fetchPage: (pageKey) => hook.onRequest(_controller, pageKey, _cancel),
      );

  /// Cancelled when the list leaves the screen (or `keys` change), so a page
  /// still loading stops instead of finishing for nobody.
  final _cancel = Cancellation();

  @override
  PagingController<int, ItemType> build(BuildContext context) => _controller;

  @override
  void dispose() {
    _cancel.cancel();
    _controller.dispose();
  }

  @override
  String get debugLabel => 'usePagingController';
}

extension PagingControllerX<ItemType> on PagingController<int, ItemType> {
  /// Runs a throwing [PageChanged] for [pageKey] and returns the page's rows,
  /// or logs the error and throws it as a [PageLoadError]. A cancelled page
  /// (the list left the screen) is not logged.
  Future<List<ItemType>> loadPageFrom(
    PageChanged<ItemType> callback,
    int pageKey, {
    Cancellation? cancelToken,
  }) async {
    final started = value;
    final Paginated<ItemType> page;
    try {
      page = await callback(pageKey, cancelToken ?? Cancellation());
    } catch (e, stackTrace) {
      if (!_isCancel(e)) AppLogger.handle(e, stackTrace);
      throw PageLoadError(e);
    }
    return takePage(page, startedFrom: started);
  }

  /// Runs an [Either]-returning [PageChangedEither] for [pageKey]: [Right]
  /// returns the page's rows, [Left] is logged and thrown as a
  /// [PageLoadError] (it lands on `value.error`).
  Future<List<ItemType>> loadPageFromEither(
    PageChangedEither<ItemType> callback,
    int pageKey, {
    Cancellation? cancelToken,
  }) async {
    final started = value;
    final Either<Failure, Paginated<ItemType>> result;
    try {
      result = await callback(pageKey, cancelToken ?? Cancellation());
    } catch (e, stackTrace) {
      if (!_isCancel(e)) AppLogger.handle(e, stackTrace);
      throw PageLoadError(e);
    }
    return result.fold((failure) {
      if (!failure.isSilent) AppLogger.handle(failure, StackTrace.current);
      throw PageLoadError(failure);
    }, (page) => takePage(page, startedFrom: started));
  }
}

bool _isCancel(Object error) =>
    error is CancelledException || (error is Failure && error.isSilent);
