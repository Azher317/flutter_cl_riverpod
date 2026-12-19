# Shared widgets

Catalogue of [lib/core/widgets/](../../lib/core/widgets/) — reusable widgets that wrap common
customizations so you don't rebuild them per screen. Behavioural rules for *authoring*
widgets live in [.claude/rules/presentation.md](../../.claude/rules/presentation.md).

## Top level

| Widget | What it is | Notes |
|---|---|---|
| [`CustomText`](../../lib/core/widgets/text.dart) | `Text` wrapper deriving a style from `bodyMedium` (`fontSize ?? 14`, `w500`, ellipsis, `maxLines ?? 100`). | `CustomText.textStyle(context, ...)` gives a ready style for `TextField`/`hintStyle`. Never a button's or chip's label: it sets the body colour (dark on a filled button). Labels are plain `Text` (`check_arch.sh` checks). |
| [`customAppBar(...)`](../../lib/core/widgets/custom_app_bar.dart) | Function returning an `AppBar` with a themed back button; falls back to `go(RouteNames.home)` when it can't pop. | For the standard back affordance; plain `AppBar` is fine otherwise (`appBarTheme` styles it). Required `leading:` — `LeadingButton.flatIcon` or `.elevatedIcon`. |
| [`FormBody`](../../lib/core/widgets/form_body.dart) | Scaffold `body:` for a scrollable form — `Form` + tap-to-dismiss-keyboard + scrollable fields + pinned action row. | Required `formKey`, `children`. Optional `actions` (each `Expanded` in a bottom row), `padding` (16), `spacing` (`Insets.medium`), `safeArea` (true), `crossAxisAlign` (stretch), `autovalidateMode`. |
| [`ColumnPadded`](../../lib/core/widgets/column_padded.dart) | `Column` with `spacing` defaulting to `Insets.medium`. | For consistently gapped stacks. A plain `Column(spacing: ...)` is equivalent when you pass an explicit gap anyway. |
| [`ControlledHeightScreen`](../../lib/core/widgets/controlled_height_screen.dart) | `SingleChildScrollView` whose child is forced to at least viewport height (`IntrinsicHeight`). | For content that must fill the screen but still scroll under a keyboard. `FormBody` already wraps it — don't nest a second one. |
| [`DirectionalIcon`](../../lib/core/widgets/directional_icon.dart) | Mirrors an `IconData` **or** an SVG horizontally: `Matrix4.rotationY(π)` in **LTR**, identity in RTL. | For arrows/chevrons authored RTL-first. Pass exactly one of `icon:` / `img:`; `iconSize` is required (nullable). Prefer Flutter's `*Directional` icons where they exist. |
| [`BreakLine`](../../lib/core/widgets/break_line.dart) | Rounded pill used as a bottom-sheet grab handle, 36 × 4 by default. | For a sheet handle; use `Divider` for separators (already themed).|
| [`AppListTile`](../../lib/core/widgets/app_list_tile.dart) | The list row: a `ListTile` (styled by `listTileTheme`) that shows an end-side chevron when it has `onTap` and no `trailing`. | Use it for every list row. The chevron mirrors in RTL. `chevron: false` for a row whose tap opens nothing further (a picker option, as in `PaginatedBottomSheet`). Its ripple shows on a coloured parent. One push per tap (`PushGuard`): a quick double tap opens one screen. |
| [`AppSwitch`](../../lib/core/widgets/app_switch.dart) | The on/off switch: the platform's own control (iOS switch on iPhone/iPad, M3 elsewhere), a `selection` haptic on change. With `label:` (and `subtitle:`) it is a whole tappable row. | The only switch in features (`check_arch.sh` blocks a raw `Switch`/`SwitchListTile`). |
| [`PushGuard`](../../lib/core/widgets/push_guard.dart) | Ignores a second tap until the first one's page has landed (or 500 ms passed). | `AppListTile` uses it. Any other tappable that opens a screen: `onTap: () => PushGuard.run(context, () => context.push(...))`. |
| [`UnsavedChangesScope`](../../lib/core/widgets/unsaved_changes_scope.dart) | Back never loses work: with `hasChanges`, system back, app-bar back, the iOS edge swipe and a tap outside a sheet ask "Discard changes?" (Keep editing / Discard); without, back works at once. | Wrap every form screen (or a form sheet's content). `onStepBack` for a multi-step form past its first step; `onDiscard: draft.clear`. A raw `PopScope` in features is blocked (`check_arch.sh`). Snippet: "Form with a draft". |
| [`FormDraftScope` / `DraftRestoreBanner`](../../lib/core/widgets/form_draft_scope.dart) | A long form's draft ([`FormDraft`](../../lib/core/forms/form_draft.dart), `useFormDraft`): saved 0.5 s after the last change, "Restore draft?" (Restore / Discard) when reopened, restored by itself after Android ended the app. | Long forms only (a short one uses `useFormChanges` for `hasChanges`). Fields: `DraftField.text` / `.value` / `.file` (by path, up to 10 MB). Call `draft.clear()` when the server accepted it. |
| [`AccountAvatar`](../../lib/core/widgets/account_avatar.dart) | Circular avatar: `CachedImage` when `imageUrl != null`, camera placeholder otherwise, optional edit badge. | For user avatars. `size` 56, `verifiedSize` 20, `isEditiable` false, `onTap`. |
| [`SvgPrefixIcon`](../../lib/core/widgets/svg_prefix_icon.dart) | 24×24 SVG sized and directionally padded for use as a field `prefixIcon`. | For `CustomTextFormField(prefixIcon: ...)`. Defaults to `colorScheme.primary`. |

## `layout/`

| Widget | What it is | Notes |
|---|---|---|
| [`ContentBox`](../../lib/core/widgets/layout/content_box.dart) | The screen's side margin: 16 on a phone, 24 on a tablet, wider past 1040 so content stays readable; plus the bottom safe area (home indicator, gesture bar), which a scroll view with its own `padding:` no longer adds. | Every scrolling screen: `ContentBox(builder: (context, padding) => ListView(padding: padding + const EdgeInsets.symmetric(vertical: Insets.medium), ...))`. **Add** to `padding`, never `copyWith(bottom: …)` (the last row would sit under the bar); only `FormBody`, which has its own `SafeArea`, replaces it. A form or reading column passes `maxWidth: Layout.singleColumnMaxWidth`. Never add the margin again inside. |
| [`TwoPane`](../../lib/core/widgets/layout/two_pane.dart) | List and details (or form and summary) side by side from 840 wide (M3 "expanded"); below that only `start` shows (a portrait iPad is one pane with the rail). | Tablet apps only. Put the phone layout in `start`. |

## `animation/`

| Widget | What it is | Notes |
|---|---|---|
| [`ReduceMotionScope`](../../lib/core/widgets/animation/reduce_motion_scope.dart) | Makes iOS Reduce Motion (and Android "Remove animations") reach `context.reduceMotion`, live. | Already above `MaterialApp` in `app.dart`. Don't add another. |
| [`StaggeredEnter`](../../lib/core/widgets/animation/staggered_enter.dart) | Fades and slides an item in, delayed by its `index`. | Wrap each item of a list that just loaded; not for later pages. Instant with reduced motion. |
| [`TabSwitcher`](../../lib/core/widgets/animation/tab_switcher.dart) | The body under a tab bar: each tab is built the first time it is chosen (its data loads then) and kept alive; switching slides, mirrored in RTL. | Sized to the current tab, so it works inside a scrolling column. Instant with reduced motion. |
| [`PullStretch`](../../lib/core/widgets/layout/pull_stretch.dart) | A header whose background stretches into the gap when the page is pulled down, so no white strip shows. | First item of the scroll view. |
| [`FieldShake`](../../lib/core/widgets/animation/field_shake.dart) | Shakes its child once each time `trigger` changes to a new non-zero value. | Bump an error counter on each rejected submit. Skipped under reduced motion. |

## Appearance (theme / language)

| API | What it is | Notes |
|---|---|---|
| [`ref.changeThemeMode` / `ref.toggleThemeMode` / `ref.changeLocale`](../../lib/core/settings/appearance_actions.dart) | The only way UI changes theme or language: circular reveal from `origin` + `selection` haptic. | Wrap the control in `TapOrigin(builder: (context, origin) => …)` and pass `origin: origin()`. |
| [`ThemeRevealHost`](../../lib/core/theme/theme_reveal.dart) | Screenshots the old frame and uncovers the new theme/locale under a growing circle. | Already in `MaterialApp.builder`. |

## `buttons/`

| Widget | What it is | Notes |
|---|---|---|
| [`FilledLoadingButton`](../../lib/core/widgets/buttons/filled_loading_button.dart) | `FilledButton` for an action that takes time: while `isLoading` it ignores taps at once; its spinner (the platform's own: iOS activity indicator on Apple platforms) shows only after 300 ms and then stays at least 500 ms (`LoadingGate`). Grows with large text (min height 52, no max). | Drive `isLoading` from `asyncValue.isLoading`. `onPressed` is non-nullable — use `isLoading` to disable. |
| [`RoundedButton`](../../lib/core/widgets/buttons/rounded_button.dart) | Circular icon button on a `Material` fill, optional badge/count. | For FAB-like circular affordances. ⚠️ Takes a full `svgPath` and calls `SvgPicture.asset` directly, unlike every other SVG site. |

## `form_fields/`

`inputDecorationTheme` ([component_themes.dart](../../lib/core/theme/component_themes.dart))
supplies fill, borders, hint style and content padding for **all** of these.

| Widget | What it is | Notes |
|---|---|---|
| [`PhoneFormField`](../../lib/core/widgets/form_fields/phone_form_field.dart) | Every phone field. Iraqi-only (`07XX XXX XXXX`, live grouping, Arabic digits, pasted `+964` handled) or international (country picker), per `AppConfig.phoneFormat`. | Send `PhoneFormField.valueOf(text)`. Flags a wrong number only when complete or unfocused. Prefill with `PhoneFormField.initialText(saved)`. |
| [`OtpField`](../../lib/core/widgets/form_fields/otp_field.dart) | N-cell one-time-code field (6 by default) on one hidden `TextField`: paste and OS code autofill work; Arabic digits accepted. | `onCompleted` verifies; set `hasError` and bump `errorTrigger` on a wrong code (shake + error haptic; next keystroke starts over). |
| [`ResendCountdown`](../../lib/core/widgets/form_fields/resend_countdown.dart) | "Resend code in 00:45", then a Resend button. | `availableAt` from the server, else now + `OtpField.resendCooldown` (45 s). |
| [`AppSearchField`](../../lib/core/widgets/form_fields/app_search_field.dart) | The search box: keeps its pill shape on focus, closes the keyboard on a tap elsewhere, clear button while it has text. | Pair with `useDebouncedSearch()` (300 ms, `Time.searchDebounce`): send `search.query` (trimmed, otherwise as typed; `ApiEnvelope.normalizeSearchQuery` for a backend that wants it normalised), show `search.debounced`. A list filtered on the device uses `matchesSearch(text, query)`, which normalises Arabic spelling ([`normalizeArabic`](../../lib/core/utils/text/normalize_arabic.dart)). Nothing found: `EmptyState.noResults`. |
| [`CustomTextFormField`](../../lib/core/widgets/form_fields/custom_text_form_field.dart) | The one text field; every other field is built on it. Text sits on the layout's start side, also when `textDirection` forces LTR (phones, prices). A number keyboard turns Arabic-Indic digits (٠–٩, ۰–۹) into 0–9 before your formatters. | Required `hintText`. Missing an option? Add a parameter here; `check_arch.sh` blocks a raw `TextFormField` in features. A number: `keyboardType: TextInputType.number` with `AsciiDigitsFormatter()` (digits) or `PriceFormatter()` (grouped amount, read with `PriceFormatter.valueOf`); never `FilteringTextInputFormatter.digitsOnly` (blocked). |
| [`PasswordFormField`](../../lib/core/widgets/form_fields/password_form_field.dart) | Password field with a show/hide button. | Built on `CustomTextFormField`. `autofillHints` (password; `newPassword` on sign-up), `errorText` for the server's message. |
| [`CustomDropdownButtonFormField<T>`](../../lib/core/widgets/form_fields/custom_drop_down_button.dart) | Themed `DropdownButtonFormField`. | For a small static option list. |
| [`CustomPaginatedDropdownFormField<T>`](../../lib/core/widgets/form_fields/custom_paginated_drop_down_form_fied.dart) | Read-only field that opens a searchable paged picker sheet and writes the choice into a `ValueNotifier<T?>`. | For server-backed lookups. Required `pagingController`, `hintText`, `valueNotifier`. Pass `labelBuilder` for type safety — the fallback is the `dynamic` [`localizedName`](../../lib/core/l10n/localized_name.dart). |
| [`CustomDatePickerFormField`](../../lib/core/widgets/form_fields/custom_date_picker_form_field.dart) | Read-only field opening the platform's date picker ([adaptive_pickers.dart](../../lib/core/widgets/form_fields/adaptive_pickers.dart): the iOS wheel in a sheet with Done on iPhone/iPad, Material's calendar elsewhere), bound to a `ValueNotifier<DateTime?>`. | Required `labelText` (localized). `check_arch.sh` blocks `showDatePicker`/`CupertinoDatePicker` outside adaptive_pickers.dart. |
| [`CustomTimePickerFormField`](../../lib/core/widgets/form_fields/custom_time_picker_form_field.dart) | Same, for `TimeOfDay` (iOS wheel, 12/24 h as the phone is set; Material clock elsewhere). | `labelText` is required — pass a localized string. |
| [`ImageFormField`](../../lib/core/widgets/form_fields/image_form_field.dart) | Pick + crop an image (`cropImage` from [image_service.dart](../../lib/core/media/image_service.dart)) with `FormField` validation. | `ImageFormField.notifier(myNotifier, ...)` binds a `ValueNotifier<CroppedFile?>` directly. |
| [`LabeledField`](../../lib/core/widgets/form_fields/labeled_field.dart) | Bold label above a group of widgets. | For a field group needing a caption that `labelText` can't express. |

Every field above checks itself the same way ([field_validation.dart](../../lib/core/widgets/form_fields/field_validation.dart)):
never while a fresh value is typed; when the user leaves it (opening its own
picker, menu or sheet doesn't count); on submit; and, once it shows an error, on
every change, so the error goes as soon as it's fixed. A new field built on
`FormField` uses `FieldValidation.mode` and wraps itself in `ValidateOnLeave`.

## `image/`

Asset constants store the **bare filename** — no directory, no extension
([assets.dart](../../lib/core/utils/constants/assets.dart)). `ImageSvg`/`ImagePng`
interpolate `assets/images/svg/$img.svg` / `assets/images/png/$img.png` themselves.

| Widget | What it is | Notes |
|---|---|---|
| [`ImageSvg`](../../lib/core/widgets/image/image_svg.dart) | Bundled SVG by bare name; `color` applies a `srcIn` filter. | `size` overrides `height`/`width`. |
| [`ImagePng`](../../lib/core/widgets/image/image_png.dart) | Bundled PNG by bare name, or a device file when `isFileImage: true`. | For bundled raster art. |
| [`CachedImage`](../../lib/core/widgets/image/cached_image.dart) | Network image that never makes the layout jump: its box has its size before it loads (`width`×`height`, or `aspectRatio`), shimmer while loading, 200 ms fade-in (none with reduced motion or from memory), broken-image retry button ≥ 48×48, decoded at the shown size × DPR (capped 2×) keeping its aspect ratio ([`BoxDecodedImage`](../../lib/core/widgets/image/box_decoded_image.dart)), rounded. | Positional `url` (nullable; blank never hits the network). Give it a size: `width`+`height`, or `aspectRatio` (the real picture's, from the API) for a full-width photo. Pass `cacheKey` when the URL carries signed/expiring params. `bin/check_arch.sh` rejects `Image.network`/`NetworkImage`/`CachedNetworkImage` elsewhere. |

## `overlay/`

| Widget | What it is | Notes |
|---|---|---|
| [`customModalBottomSheet(...)`](../../lib/core/widgets/overlay/custom_modal_bottom_sheet.dart) | `showModalBottomSheet` with root navigator, safe area, 75%-height default, optional drag handle. | Surface/shape/clip come from `bottomSheetTheme`; only sizing and behaviour are arguments. While a form inside has unsaved changes (`UnsavedChangesScope`) it can't be dragged closed; a tap outside asks. |
| [`PaginatedBottomSheet<T>`](../../lib/core/widgets/overlay/paginated_bottom_sheet.dart) | Searchable, paginated picker list (`AppSearchField` + debounced search + `AppPagedList`; "No results for ‹query›" + Clear when a search finds nothing). | Pass as the `child:` of `customModalBottomSheet`. It does **not** create the controller — the caller owns it (an `AppPagingController` from the paging hooks). |
| [`showAppDialog` / `showConfirmDialog` / `showInfoDialog` / `showDiscardChangesDialog`](../../lib/core/widgets/overlay/app_dialog.dart) | The one way to open a dialog. `showConfirmDialog` (returns `true` only on confirm; `cancelLabel`, `destructive`) and `showInfoDialog` (one button, can't be skipped) are drawn the platform's way: the iOS alert on Apple platforms, Material elsewhere. `showDiscardChangesDialog` is the shared "Discard changes?". `showAppDialog` is for a custom dialog body (brand look). | `check_arch.sh` blocks a raw `showDialog` in features. `UnsavedChangesScope` opens the discard dialog itself. |
| [`CustomDialog`](../../lib/core/widgets/overlay/custom_dialog.dart) | Title + any content + localized Cancel / Add row (Cancel a plain text button, Add at the end). | For a form inside a dialog. Open it with `showAppDialog`. |

Dialog buttons: Cancel / Keep is always a plain text button; only a destructive
confirm (Delete, Discard) is drawn in the error colour (`destructive: true`).

`AlertDialog` is themed via `dialogTheme`:

```dart
showAppDialog<void>(
  context,
  builder: (BuildContext context) => AlertDialog(
    title: Text(context.l10n.someTitle),
    content: Text(context.l10n.someBody),
    actions: <Widget>[
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(context.l10n.cancel),
      ),
    ],
  ),
);
```

## `state_ui/`

| Widget | What it is | Notes |
|---|---|---|
| [`AppAsyncView`](../../lib/core/widgets/state_ui/app_async_view.dart) | **The one way a screen shows data it loads**: loading (skeleton after 300 ms, held 500 ms, "still loading" at 5 s), data, empty, reload bar, pull-to-refresh, failed refresh (data stays + one snackbar + "updated X ago"), full error with the failure's own message + Retry; data from the device's cache (`Cached` with `savedAt`) shows with "updated X ago" and no error; when the connection comes back, a load that failed for it (or cached data) loads again by itself. | Pass `ref.watch(provider)`; see "Async screen" below. A read that keeps its last good answer (`cachedRead`, data-layer.md) gives `AsyncValue<Cached<T>>`: `data: (context, c) => List(c.data)`. `bin/check_arch.sh` rejects `.when`/`.whenData`/`.maybeWhen` in feature screens and widgets. |
| [`OfflineBanner`](../../lib/core/widgets/state_ui/offline_banner.dart) | "No internet connection": a slim bar under the status bar while the server can't be reached; announced once; no fade under reduced motion. | Placed **once**, in `lib/app.dart`'s builder over every route (fed by `connectionProvider`: `serverDown` makes it read "Can't reach the server"); never per screen. `OfflineBanner.recheck(context)` checks the server at once (Retry on a no-connection error does it). `OfflineBanner.offlineOf(context)` tells the widgets below (`AppAsyncView` and `AppPagedList` reload by themselves when it turns back online). |
| [`LastUpdatedLabel`](../../lib/core/widgets/state_ui/last_updated_label.dart) | "Updated just now / N minutes / N hours ago / yesterday / N days ago" for a `DateTime`: "Updated" around `RelativeTime.of` ([relative_time.dart](../../lib/core/utils/time/relative_time.dart)), in every language's plural forms; redraws each minute. | `AppAsyncView` shows it after a failed refresh, and over cached data with its save time. |
| [`AppSkeleton`](../../lib/core/widgets/state_ui/app_skeleton.dart) | The loading look: the real widgets drawn as shimmering bones while `enabled`. | Feed the real widgets placeholder data; see "Loading states" in presentation.md. |
| [`StateMessage`](../../lib/core/widgets/state_ui/state_message.dart) | Base layout: centred icon + title (+ optional message + action). | Use directly for a state the two presets don't cover. |
| [`EmptyState`](../../lib/core/widgets/state_ui/empty_state.dart) | Preset: `Icons.inbox_outlined` + title. Never Retry: nothing failed. | The empty-list state. Required `title` — e.g. `context.l10n.noItemsFoundError`. A search that found nothing: `EmptyState.noResults(context, query:, onClear:)` ("No results for ‹query›" + Clear search). |
| [`AppPagedList<T>`](../../lib/core/pagination/app_paged_list.dart) | **The one way a screen shows a paged list**: lazy rows; first page as the screen's skeleton row (×8 in `AppSkeleton`); first-page error = `DefaultErrorWidget` (failure's message + Retry); next-page error = one inline row (message + Retry), rows stay; empty = the screen's `EmptyState`, no Retry; "That's everything" at the end; pull-to-refresh keeps the rows until page 1 arrives (failure: rows stay + one snackbar); a page that failed for the connection loads again by itself when it is back. | `controller:` from `usePagingControllerEither`, `itemBuilder`, `skeletonRow` (the real row over placeholder data), `empty`, `separatorBuilder`, `padding` (from `ContentBox`). A grid or sliver layout uses `controller.defaultListDelegate(...)` for the same states. `bin/check_arch.sh` rejects `PagedListView`/`PagingListener` in features. |
| [`DefaultErrorWidget`](../../lib/core/widgets/state_ui/default_error_widget.dart) | Preset: error icon in `colorScheme.error` + the error's message + optional retry. | The whole-screen error state (`AppAsyncView` uses it). Takes `(error, stackTrace)` positionally. A `Failure` shows its own message (`localizeFailure`: offline reads differently from a server error); anything else the generic one, never `error.toString()`. A screen with its own wording passes `title:` and `retryLabel:`. Retry on a `NetworkFailure` checks the server once first (`OfflineBanner.recheck`). |

## Snippets (the non-obvious ones)

**Async screen — `AppAsyncView`, the only way**

The provider loads in `build()` and throws its Failure, so the app retry
policy can retry a transient one (data-layer.md):

```dart
@riverpod
Future<List<ItemEntity>> items(Ref ref) async {
  final result = await ref
      .read(getItemsUseCaseProvider)
      .call(cancelToken: ref.cancelToken());
  return result.fold((failure) => throw failure, (items) => items);
}
```

```dart
AppAsyncView(
  value: ref.watch(itemsProvider),
  // The real list, fed placeholders, drawn as bones (presentation.md).
  skeleton: (context) => ItemsList(items: ItemEntity.placeholders(6)),
  data: (context, items) => ItemsList(items: items),
  isEmpty: (items) => items.isEmpty,
  empty: (context) => EmptyState(title: context.l10n.noItemsFoundError),
  onRetry: () => ref.invalidate(itemsProvider),
  onRefresh: () => ref.refresh(itemsProvider.future), // optional
)
```

Never `state.when(...)` (`bin/check_arch.sh` fails on it in a screen): its
defaults replace the data on screen with an error when a refresh fails, flash
the skeleton for a fast answer and spin in silence on a slow one.
`AppAsyncView` handles every state the same way:

| State | Shown |
|---|---|
| Loading, no data (also while Riverpod retries) | Nothing for 300 ms, then the skeleton, kept ≥ 500 ms; at 5 s a "still loading" line |
| Data | `data` |
| Data, `isEmpty` | `empty` (never while loading or on error) |
| Pull-to-refresh | The data; only the refresh indicator moves |
| Reloading (a watched value changed) | The data + a thin bar on top after 300 ms |
| Refresh failed | The data + the failure once as a snackbar + "updated X ago" |
| Error, no data | The failure's own message + Retry |
| Silent failure (cancelled) | What was there |
| Not a `Failure` | The generic message + Retry; logged |

The error and empty states and the "still loading" line are announced to screen
readers once; with reduced motion the bar stands still. `data` should be
scrollable when `onRefresh` is set.

**Snackbars** ([snackbar.dart](../../lib/core/messaging/snackbar.dart)): text only,
at most 2 lines, one at a time. Without an action: 4 s (up to 10 s for long
text). With an action (Retry, Open, Undo): stays, with a close button, until
the user acts or dismisses it; never put a decision in a snackbar that hides.

**Undo (soft delete)**: for an action the user can take back, do it in the UI at
once and send it only when the snackbar closes without Undo:

```dart
final removed = items.removeAt(index);            // gone from the list now
setState(() {});
await showUndoSnackbar(
  context.l10n.itemRemoved,
  onUndo: () => setState(() => items.insert(index, removed)),   // nothing sent
  onCommit: () => ref.read(removeItemProvider.notifier).remove(removed.id),
);
```

The notifier keeps the item out of its state while the snackbar shows; a commit
that fails puts it back with `context.showFailure`. If the app is closed while
the snackbar is up, nothing was sent: the item is still there next time (the
safe side). Never use Undo for what can't be taken back (a payment, a message
sent): ask first with `showConfirmDialog(destructive: true)`.

**Transient action failure — snackbar, not a full-screen error**
(from [login_screen.dart](../../lib/features/auth/presentation/screens/login_screen.dart))

```dart
ref.listen<AsyncValue<void>>(loginProvider, (previous, next) {
  if (next is AsyncError) {
    final error = next.error;
    if (error is Failure) {
      context.showFailure(error);                       // localized, central switch
    } else {
      AppMessenger.show(context.l10n.defaultErrorMessage, type: MessageType.error);
    }
  }
});
```

`AppAsyncView` (which uses `DefaultErrorWidget`) when the screen's *content* failed to load; `context.showFailure(failure)`
when an *action* failed on a screen that still renders. `AppMessenger.show(String, type:, action:)` is
the escape hatch for non-`Failure` messages.

**Paged list**

```dart
class ItemsScreen extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = useDebouncedSearch();
    final controller = usePagingControllerEither<ItemEntity>(
      listen: (page, cancelToken) => ref.read(getItemsUseCaseProvider).call(
        ItemsParams(page: page, query: search.query, limit: defaultLimitSize),
        cancelToken: cancelToken,        // cancelled when the list leaves
      ),
      keys: [search.query],   // a new query: new list; the old request is cancelled
    );

    return ContentBox(
      builder: (context, padding) => AppPagedList<ItemEntity>(
        controller: controller,
        padding: padding,
        itemBuilder: (context, item, index) => ItemTile(item),
        // The real row over placeholder data: the first page's skeleton.
        skeletonRow: (context) => ItemTile(ItemEntity.placeholder()),
        // Never Retry here: nothing failed.
        empty: (context) => search.query.isEmpty
            ? EmptyState(title: context.l10n.noItemsYet)
            : EmptyState.noResults(
                context,
                query: search.debounced,
                onClear: search.controller.clear,
              ),
      ),
    );
  }
}
```

**Paged picker in a sheet** (what
[`CustomPaginatedDropdownFormField`](../../lib/core/widgets/form_fields/custom_paginated_drop_down_form_fied.dart)
does)

```dart
await customModalBottomSheet(
  context,
  child: PaginatedBottomSheet<CityEntity>(
    titleText: context.l10n.select,
    pagingController: controller,          // created by the caller's hook
    labelBuilder: (city) => city.name,
    onSearch: (query) => queryNotifier.value = query,   // sheet then calls refresh()
    onSelect: (city) {
      selection.value = city;
      GoRouter.of(context).pop();
    },
  ),
);
```

**Form screen** (the sign-in screen is the full example:
[login_screen.dart](../../lib/features/auth/presentation/screens/login_screen.dart))

```dart
enum _Field { phone, quantity }

final serverErrors = useServerFieldErrors({
  _Field.phone: phoneController,
  _Field.quantity: quantityController,
});

ref.listen(placeOrderProvider, (_, next) {
  if (next case AsyncError(:final Failure error)) {
    // A 422's field messages go under their fields; the rest to a snackbar.
    serverErrors.show(context.showFailureOnFields(
      error, {'phoneNumber': _Field.phone, 'quantity': _Field.quantity},
    ));
  }
});

void submit() {
  // Wrong: scrolls to the first wrong field, focuses it, reads its error.
  if (!formKey.submit()) return AppHaptics.error();
  ref.read(placeOrderProvider.notifier).send(...); // ignores a second call while loading
}

Scaffold(
  body: FormBody(
    formKey: formKey,
    children: [
      PhoneFormField(
        controller: phoneController,
        errorText: serverErrors[_Field.phone],
      ),
      CustomTextFormField(
        controller: quantityController,
        hintText: context.l10n.quantity,
        keyboardType: TextInputType.number,
        inputFormatters: const [AsciiDigitsFormatter()],
        errorText: serverErrors[_Field.quantity],
        validator: context.validator.required().build(),
      ),
    ],
    actions: [
      FilledLoadingButton(
        onPressed: submit,
        isLoading: state.isLoading,
        child: Text(context.l10n.send),
      ),
    ],
  ),
)
```

A sign-in or sign-up form wraps its `FormBody` in `AutofillGroup` and calls
`TextInput.finishAutofillContext()` when the server accepts it, so password
managers fill and save it.

**Form with a draft** (a long form: unsaved changes ask before leaving; the fields
are kept as the user types and offered back when reopened)

```dart
class NewOrderScreen extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final notes = useTextEditingController();
    final photo = useValueNotifier<CroppedFile?>(null);
    final draft = useFormDraft(ref, id: 'orders.new', fields: {
      'notes': DraftField.text(notes),
      'photo': DraftField.file(photo, path: (f) => f.path, fromPath: CroppedFile.new),
    });
    ref.listen(newOrderProvider, (_, next) {
      if (next case AsyncData()) unawaited(draft.clear());  // the server has it
    });
    return FormDraftScope(
      draft: draft,
      child: UnsavedChangesScope(
        hasChanges: draft.hasChanges,
        onDiscard: draft.clear,
        child: Scaffold(
          appBar: customAppBar(context, leading: LeadingButton.flatIcon),
          body: FormBody(
            formKey: formKey,
            children: [
              const DraftRestoreBanner(),
              CustomTextFormField(controller: notes, hintText: context.l10n.notes),
              ImageFormField.notifier(photo, ...),
            ],
            actions: [/* FilledLoadingButton(onPressed: submit, …) */],
          ),
        ),
      ),
    );
  }
}
```

A short form keeps no draft: `final changes = useFormChanges({...})` and
`UnsavedChangesScope(hasChanges: changes.hasChanges, ...)`. A multi-step form adds
`onStepBack: step > 0 ? () => step.value-- : null`. A form in a sheet: put the
`UnsavedChangesScope` inside the sheet's `child:`.

`context.validator` ([common_extensions.dart](../../lib/core/utils/extensions/common_extensions.dart))
returns a `form_validator` builder already wired to the localized `AppFormValidatorLocale`.
`formKey.submit()` is the guard idiom: false when a field is wrong, after taking
the user to it. An Iraqi number inside another field: `.iraqiPhoneNumber(context)`
(the same check as `PhoneFormField`).

## Hooks-based widgets

`HookConsumerWidget`: `CustomDatePickerFormField`, `CustomTimePickerFormField`,
`CustomPaginatedDropdownFormField`, `PaginatedBottomSheet`, `CustomDialog`. Their
hooks are internal — **callers don't need to be hook widgets**.

You must be in a `HookWidget` / `HookConsumerWidget` / `StatefulHookConsumerWidget`
yourself to call `usePagingController`, `usePagingControllerEither`,
`useDebouncedSearch`, `useDebounce`, `useFormChanges`, `useFormDraft`, `useTextEditingController`, `useFocusNode`,
`useMemoized`, `useEffect`. Standard hook rules apply: call unconditionally, never
inside a loop or `if`, same order every build.
