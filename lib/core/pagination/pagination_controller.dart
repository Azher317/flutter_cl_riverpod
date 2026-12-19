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
/// use case: it is cancelled when the list resets (a new query, a pull) or
/// leaves the screen.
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

/// The app's paging controller: the package's [PagingController] plus
///
/// - [pullToRefresh]: keeps the rows on screen until page 1 of the new data
///   arrives, then swaps them (the package's [refresh] clears them at once);
/// - one [Cancellation] per generation: [refresh], [pullToRefresh] and
///   [dispose] cancel the request still running, so an old answer (a
///   previous search query) can never replace a newer one.
///
/// Made by [usePagingController] / [usePagingControllerEither]; shown by
/// `AppPagedList`.
class AppPagingController<T> extends PagingController<int, T> {
  AppPagingController({
    required PageChanged<T> load,
    int firstPageKey = firstPage,
  }) : this._(load, firstPageKey, _Self<T>());

  AppPagingController._(this._load, this.firstPageKey, _Self<T> self)
    : super(
        getNextPageKey: (state) {
          final last = state.keys.lastOrNull;
          return last == null ? firstPageKey : last + 1;
        },
        fetchPage: (pageKey) => self.controller._fetchNext(pageKey),
      ) {
    self.controller = this;
  }

  /// Throws a [PageLoadError] on failure (the hooks wrap the screen's fetch).
  final PageChanged<T> _load;

  final int firstPageKey;

  Cancellation _token = Cancellation();

  /// The token of the request running now; cancelled by the next reset.
  @visibleForTesting
  Cancellation get cancelToken => _token;

  void _newGeneration() {
    _token.cancel();
    _token = Cancellation();
  }

  Future<List<T>> _fetchNext(int pageKey) async {
    final started = value;
    final page = await _load(pageKey, _token);
    return takePage(page, startedFrom: started);
  }

  /// Starts again from an empty list (the first page shows its skeleton):
  /// for a new query or filter. Cancels the request still running.
  @override
  void refresh() {
    _newGeneration();
    super.refresh();
  }

  /// Pull-to-refresh: loads page 1 while the rows stay on screen, then
  /// swaps them in one go. Cancels the request still running, and next-page
  /// loads wait until it ends.
  ///
  /// When it fails and rows are on screen they stay and the [PageLoadError]
  /// is rethrown (the list shows it once); with no rows the error becomes the
  /// first-page error. A newer reset makes it end quietly.
  Future<void> pullToRefresh() async {
    _newGeneration();
    final token = _token;
    final op = operation = Object();
    try {
      final page = await _load(firstPageKey, token);
      if (!identical(op, operation)) return;
      value = PagingState<int, T>(
        pages: [page.result],
        keys: [firstPageKey],
        hasNextPage: !page.isLastPage(loadedBefore: 0),
      );
    } on Object catch (error) {
      if (!identical(op, operation)) return;
      if (value.items.isEmpty) {
        value = value.copyWith(error: error, isLoading: false);
        return;
      }
      rethrow;
    } finally {
      if (identical(op, operation)) operation = null;
    }
  }

  @override
  void dispose() {
    _token.cancel();
    super.dispose();
  }
}

/// Lets the super constructor's fetch callback reach the controller.
class _Self<T> {
  late AppPagingController<T> controller;
}

/// Creates an [AppPagingController] wired to a [PageChanged] fetch function
/// that throws on failure.
const usePagingController = _PagingControllerHookCreator();

/// Creates an [AppPagingController] wired to a [PageChangedEither] fetch
/// function that returns the project-standard [Either].
const usePagingControllerEither = _PagingControllerHookCreatorEither();

class _PagingControllerHookCreator {
  const _PagingControllerHookCreator();

  AppPagingController<ItemType> call<ItemType>({
    int page = firstPage,
    required PageChanged<ItemType> listen,
    List<Object?>? keys,
  }) {
    return use(
      _PagingControllerHook<ItemType>(
        page: page,
        load: (pageKey, cancelToken) =>
            _loadThrowing(listen, pageKey, cancelToken),
        keys: keys,
      ),
    );
  }
}

class _PagingControllerHookCreatorEither {
  const _PagingControllerHookCreatorEither();

  AppPagingController<ItemType> call<ItemType>({
    int page = firstPage,
    required PageChangedEither<ItemType> listen,
    List<Object?>? keys,
  }) {
    return use(
      _PagingControllerHook<ItemType>(
        page: page,
        load: (pageKey, cancelToken) =>
            _loadEither(listen, pageKey, cancelToken),
        keys: keys,
      ),
    );
  }
}

class _PagingControllerHook<ItemType>
    extends Hook<AppPagingController<ItemType>> {
  const _PagingControllerHook({
    required this.page,
    required this.load,
    super.keys,
  });

  final int page;
  final PageChanged<ItemType> load;

  @override
  _PagingControllerHookState<ItemType> createState() {
    return _PagingControllerHookState<ItemType>();
  }
}

class _PagingControllerHookState<ItemType>
    extends
        HookState<
          AppPagingController<ItemType>,
          _PagingControllerHook<ItemType>
        > {
  // Each page request goes through the `hook` getter, which always returns
  // the *current* hook, so the fetch closure (and any state it captures, e.g.
  // a search query) is read at request time, not frozen at construction.
  late final AppPagingController<ItemType> _controller =
      AppPagingController<ItemType>(
        firstPageKey: hook.page,
        load: (pageKey, cancelToken) => hook.load(pageKey, cancelToken),
      );

  @override
  AppPagingController<ItemType> build(BuildContext context) => _controller;

  /// Cancels the page still loading, so it stops instead of finishing for
  /// nobody.
  @override
  void dispose() => _controller.dispose();

  @override
  String get debugLabel => 'usePagingController';
}

/// Runs a throwing [PageChanged]; logs the error (a cancelled page is not
/// logged) and throws it as a [PageLoadError].
Future<Paginated<T>> _loadThrowing<T>(
  PageChanged<T> callback,
  int pageKey,
  Cancellation cancelToken,
) async {
  try {
    return await callback(pageKey, cancelToken);
  } catch (e, stackTrace) {
    if (!_isCancel(e)) AppLogger.handle(e, stackTrace);
    throw PageLoadError(e);
  }
}

/// Runs an [Either]-returning [PageChangedEither]: [Right] is the page,
/// [Left] is logged (unless silent) and thrown as a [PageLoadError] (it
/// lands on `value.error`).
Future<Paginated<T>> _loadEither<T>(
  PageChangedEither<T> callback,
  int pageKey,
  Cancellation cancelToken,
) async {
  final Either<Failure, Paginated<T>> result;
  try {
    result = await callback(pageKey, cancelToken);
  } catch (e, stackTrace) {
    if (!_isCancel(e)) AppLogger.handle(e, stackTrace);
    throw PageLoadError(e);
  }
  return result.fold((failure) {
    if (!failure.isSilent) AppLogger.handle(failure, StackTrace.current);
    throw PageLoadError(failure);
  }, (page) => page);
}

bool _isCancel(Object error) =>
    error is CancelledException || (error is Failure && error.isSilent);
