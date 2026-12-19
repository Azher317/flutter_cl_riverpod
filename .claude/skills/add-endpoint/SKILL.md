---
name: add-endpoint
description: Add one API call to a feature that already exists (for example "add GET /orders/{id}" or "call the cancel endpoint"). Use instead of add-feature when the feature folder is already there.
argument-hint: <feature> <METHOD /path>
---

# Add an endpoint to an existing feature

Arguments: `$ARGUMENTS` (the feature, then the method and path).

1. **Ask: "Is the backend for this endpoint ready?"**
   - Ready: read its request and response in `docs/api/`.
   - Not ready: write `docs/api/drafts/<feature>.md` first and follow "Fake
     data" in `.claude/rules/data-layer.md`.
2. **Endpoint constant** in `lib/core/network/endpoints.dart`.
3. **Model** in `data/models/` (Freezed + json_serializable, with
   `.toEntity()`). Dates use `NullableDateTimeConvertor`.
4. **Data source method** calling `ApiConsumer`; it already receives the
   unwrapped payload (`ApiEnvelope.data`). For a page, parse with
   `ApiEnvelope.page(payload, Model.fromJson)`.
   User-only data makes no call for a guest (rule 20).
5. **Repository method** wrapped in `guard()`; add it to the domain contract.
   A read worth showing offline (not a write, not a paged list) keeps its last
   good answer instead: `cachedRead(ReadKey(Endpoints.x, params), call,
   codec: ..., toEntity: ...)`, returning `Either<Failure, Cached<T>>`; the
   repository adds `with CachedReads` and gets `ref.watch(readCacheProvider)`
   in `di/` (.claude/rules/data-layer.md "Last good answer").
6. **Usecase** (one per operation) and its provider in `di/`.
7. **Notifier**: a load throws its Failure from `build()` (retried when
   transient); an action sets `AsyncLoading`, then `.fold()`s the `Either`
   (never retried), `if (!ref.mounted) return;` after the await. Both pass
   `cancelToken: ref.cancelToken()`; every layer down to the `ApiConsumer`
   call takes and passes an optional `Cancellation? cancelToken`.
8. **Tests**: as [testing.md](../../rules/testing.md) "What" says for the
   data source, repository and notifier.
9. Run the `verify` skill.

Copy the shape of the matching `auth` file for each step.
