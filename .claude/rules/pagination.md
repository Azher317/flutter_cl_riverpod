---
paths:
  - "lib/core/pagination/**"
---

# Pagination

[lib/core/pagination/](../../lib/core/pagination/) wraps `infinite_scroll_pagination` 6.x
behind two hooks in
[pagination_controller.dart](../../lib/core/pagination/pagination_controller.dart):

- `usePagingController` — fetch signature `Future<Paginated<T>> Function(int page, Cancellation cancelToken)`, throws on failure.
- `usePagingControllerEither` — fetch returns `Future<Either<Failure, Paginated<T>>>`; `Left` lands on `controller.value.error` as a `PageLoadError` (its `cause` is the `Failure`).

Pass the `cancelToken` on to the use case: the hook cancels it when the list leaves
the screen (or `keys` change), and a cancelled page is not logged.

Both must be called from a `HookWidget`/`HookConsumerWidget`. Each page request is
routed through the *current* hook, so the fetch closure (and any state it captures,
such as a search term) is read at request time, not frozen at construction.
Pass `keys:` when you want the controller **recreated** (full reset to page 1);
call `controller.refresh()` when you only want a refetch.

Server pages implement `Paginated<T>`
([paginated.dart](../../lib/core/network/paginated.dart)); `ApiEnvelope.page`
([api_envelope.dart](../../lib/core/network/api_envelope.dart)) parses this backend's
page shape into an `ApiPage<T>`. `takePage` decides last-page from the rows actually
returned, never an assumed page size. List UI is a `PagedListView(state:, fetchNextPage:)`
inside `PagingListener(controller: ...)`, with
`controller.defaultListDelegate(context: ..., itemBuilder: ...)`
([paging_list_delegate.dart](../../lib/core/pagination/paging_list_delegate.dart)), which
supplies the loading / error+retry / empty indicators.
