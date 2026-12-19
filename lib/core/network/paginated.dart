import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

/// Shape every paginated payload exposes to [PaginatedExtension.takePage],
/// regardless of the wire format it was parsed from (see `ApiEnvelope.page`).
abstract interface class Paginated<T> {
  List<T> get result;

  int get total;
}

const int defaultLimitSize = 25;
const int firstPage = 1;

extension PaginatedExtension<T> on PagingController<int, T> {
  /// Returns [data]'s rows for the controller to append, first marking the
  /// list finished when this was its last page. The last page is decided from
  /// the items actually returned, never from an assumed page size: a short
  /// page (fewer rows than requested) or an empty page closes the list instead
  /// of drifting or looping.
  ///
  /// [startedFrom] is the state when the request began: when the state has
  /// changed since (a `refresh()` mid-request), the result is stale and the
  /// fresh list is left as it is.
  List<T> takePage(
    Paginated<T> data, {
    required PagingState<int, T> startedFrom,
  }) {
    final loaded = (startedFrom.items?.length ?? 0) + data.result.length;
    final isLastPage = data.result.isEmpty || loaded >= data.total;
    if (isLastPage && identical(value, startedFrom)) {
      value = value.copyWith(hasNextPage: false);
    }
    return data.result;
  }
}
