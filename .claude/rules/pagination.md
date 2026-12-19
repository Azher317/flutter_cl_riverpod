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

Both return an `AppPagingController<T>` (a `PagingController`). Pass the
`cancelToken` on to the use case: each reset (`refresh()`, `pullToRefresh()`,
`keys` changing, the list leaving the screen) cancels the request still running,
so an old answer (an earlier search) never replaces a newer one; a cancelled
page is not logged.

Both must be called from a `HookWidget`/`HookConsumerWidget`. Each page request is
routed through the *current* hook, so the fetch closure (and any state it captures,
such as a search term) is read at request time, not frozen at construction.
Pass `keys:` when you want the controller **recreated** (full reset to page 1);
`controller.refresh()` starts again from an empty list (a new query or filter:
the skeleton shows); `controller.pullToRefresh()` keeps the rows on screen until
page 1 arrives, then swaps them (`AppPagedList`'s pull does this).

Server pages implement `Paginated<T>`
([paginated.dart](../../lib/core/network/paginated.dart)); `ApiEnvelope.page`
([api_envelope.dart](../../lib/core/network/api_envelope.dart)) parses this backend's
page shape into an `ApiPage<T>`. `takePage` decides last-page from the rows actually
returned, never an assumed page size.

List UI is `AppPagedList<T>`
([app_paged_list.dart](../../lib/core/pagination/app_paged_list.dart)): lazy rows,
pull-to-refresh, and every state from
`controller.defaultListDelegate(...)`
([paging_list_delegate.dart](../../lib/core/pagination/paging_list_delegate.dart)):

| State | Shown |
|---|---|
| first page loading | the screen's `skeletonRow` (real row, placeholder data) ×8 in `AppSkeleton`; never a spinner |
| first page failed | `DefaultErrorWidget`: the failure's own message + Retry (as `AppAsyncView`) |
| first page empty | the screen's `EmptyState`, never Retry (nothing failed); a search: `EmptyState.noResults` |
| next page loading / failed | a small spinner / one row with the message + Retry; the rows stay |
| no more pages | "That's everything" |
| pull failed | the rows stay, the failure once as a snackbar |

Search: `useDebouncedSearch()` waits 300 ms; send `search.query` (trimmed,
otherwise as typed), key the controller on it or call `refresh()` when it
changes, and show `EmptyState.noResults` when it finds nothing. Arabic spelling
(أ→ا, ة→ه, …) is normalised only on the device: a list filtered there uses
`matchesSearch` (lib/core/utils/text/normalize_arabic.dart). A backend that
wants the query normalised too turns on `ApiEnvelope.normalizeSearchQuery`
(docs/guides/new-backend.md).

Features never use `PagedListView`/`PagingListener` themselves (checked); a grid
or sliver layout passes `controller.defaultListDelegate(...)` to its paged widget.
