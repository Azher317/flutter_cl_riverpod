---
paths:
  - "lib/features/*/presentation/**"
  - "lib/core/widgets/**"
---

# Widget authoring rules

Before writing a widget, read the catalogue tables at the top of
[docs/guides/widgets.md](../../docs/guides/widgets.md) (up to "Snippets"); open its
Snippets section only for a widget you use.

1. **Theme over hardcoding.** Colours: `context.colorScheme`, `context.appStatusColors`,
   never `Colors.x` or `Color(0x…)`; text: `context.textTheme`, never `fontSize: 14` or
   `TextStyle(fontFamily: ...)`; spacing: `Insets`, never raw `EdgeInsets` numbers (all
   enforced by bin/check_arch.sh). Radii, icons, durations: `BorderSize`/`IconSize`/`Time`. A widget written as `scheme.primary` is automatically correct in dark
   mode; a literal hex is frozen to one theme forever.
2. **Style once, in the theme.** If three widgets need the same look, add or extend a
   builder in [component_themes.dart](../../lib/core/theme/component_themes.dart) instead of
   repeating a `style:` at each call site.
3. **Localization over literals.** Every user-visible string is `context.l10n.<key>`
   (add-string skill), added to every ARB the app ships; no text typed into UI code.
   bin/check_arch.sh catches Arabic text only; English literals are on you.
   Proper nouns are the only exception (and deserve a comment).
4. **Reuse before writing (rule 17).** Before building a widget, check
   [widgets.md](../../docs/guides/widgets.md), `lib/core/widgets/` and `lib/shared/`.
   - One almost fits: add a parameter to it, keep every current use working
     and its tests passing. Never fork it. After changing a shared widget, run
     the tests of every folder that uses it
     (`grep -rl <WidgetName> lib/features test/features`) before the gates.
   - None fits: say why in the plan, then build it in `core/widgets/` if it
     names no business word and could drop into an unrelated app unchanged,
     otherwise in `lib/shared/`. Add one line for it to `widgets.md`.
   - A feature's `presentation/widgets/` holds only private pieces of that
     feature's screens.
   - When a second feature needs data another feature changes (a product
     became unavailable), share it through a provider in `lib/shared/` that
     both watch; never reach into the other feature.
5. **RTL correctness.** Prefer `EdgeInsetsDirectional` / `AlignmentDirectional` /
   `BorderRadiusDirectional` over their LTR-fixed counterparts (see
   [svg_prefix_icon.dart](../../lib/core/widgets/svg_prefix_icon.dart)). Never
   hardcode `TextAlign.left`/`right`. The one allowed exception is
   `CustomTextFormField`, which picks `right`/`left` from the layout direction
   so a forced-LTR field (a phone number) still lines up with the other fields
   in Arabic; `TextAlign.start` would follow the field's own LTR direction.
   Use `DirectionalIcon` for arrows that must flip; the Material back arrows
   in `customAppBar` already flip by themselves
   ([custom_app_bar_test.dart](../../test/core/widgets/custom_app_bar_test.dart)). Fonts follow the locale automatically via `AppFontScheme.of(locale)` — never
   name a family in a widget.
6. **Size.** Keep a file under ~300 lines and one screen per file. A screen that grows
   past that splits its sections into `widgets/` files (private `_Section` classes
   moved out as public, feature-local widgets).
7. **Motion and haptics** follow [motion-feedback.md](motion-feedback.md) and
    [docs/guides/haptics.md](../../docs/guides/haptics.md).
8. **Phone numbers** are always `PhoneFormField` and sent as
    `PhoneFormField.valueOf(text)`; the format (Iraqi-only or international) is
    `AppConfig.phoneFormat`, chosen once per app. Other numbers: a number
    keyboard with `AsciiDigitsFormatter` or `PriceFormatter`, so Arabic-Indic
    digits (٠–٩, ۰–۹) count; never `FilteringTextInputFormatter.digitsOnly`
    (checked). One Iraqi-number check: `IraqiPhone.isValid`.
    **Forms**: fields check themselves on leaving and, once wrong, on every
    change (`FieldValidation`); submit with `if (!formKey.submit()) return;`
    (scrolls to, focuses and announces the first wrong field); a 422's field
    messages go under their fields with `context.showFailureOnFields` +
    `useServerFieldErrors`; a notifier ignores a second send while loading;
    sign-in and sign-up sit in an `AutofillGroup` and call
    `TextInput.finishAutofillContext()` on success ([widgets.md](../../docs/guides/widgets.md) "Form screen").
9. **Platform controls and touch** ([theming.md](theming.md) "The look"): use
    `AppSwitch`, `showConfirmDialog`, the picker fields and
    `CircularProgressIndicator.adaptive()`; they show the iOS control on Apple
    platforms. Everything tappable is at least 48 × 48; an icon-only button
    gets a `tooltip:` (its spoken label).
10. **Lists and the bottom bar:** add to `ContentBox`'s padding
    (`padding + const EdgeInsets.symmetric(vertical: Insets.medium)`), never
    replace its bottom: it carries the home indicator / gesture bar inset.
11. **MediaQuery reads are narrow.** `MediaQuery.sizeOf(context)` / `paddingOf` /
    `viewInsetsOf` (or `context.width/height`), never `MediaQuery.of(context).x`: the
    latter rebuilds the widget on every keyboard, inset or text-scale change.

12. **Tests** (overflow at every size, provider overrides): see
    [testing.md](testing.md).

## Loading states (skeletons)

0. **Screens show async state only through `AppAsyncView`** (no `.when` in screens, checked; [widgets.md](../../docs/guides/widgets.md) "Async screen").
   It also covers being offline: cached data with "updated X ago", and a reload by
   itself when the connection is back. The offline banner is app-wide
   (`OfflineBanner` in `lib/app.dart`); a screen never adds its own.
1. **A screen that loads data shows a skeleton, not a spinner.** Spinners are for
   actions (a button submitting), not for content.
2. **The skeleton is the real screen.** `AppAsyncView`'s `skeleton:` returns the
   real widgets (it wraps them in `AppSkeleton`) fed placeholder data
   (`Entity.placeholder()` / `Entity.placeholders(n)`, defined next to the entity in
   the feature's `presentation/` layer, never in `domain/`). Never hand-draw a second
   layout of grey boxes: it drifts from the real one, and the screen jumps when data
   arrives.
3. **Same size as the data.** Placeholder text has a realistic length (a name ~12
   characters, a title ~30), lists show as many rows as fit one screen (usually 5–8),
   images keep their real aspect ratio. When data arrives, nothing moves; the bones
   simply turn into content.
4. **Only the part that loads.** App bar, tabs, filters and already-known content stay
   real; only the region waiting for data is skeletonized (`AppAsyncView` wraps
   only that region). Pull-to-refresh, reloads and pagination keep the old data
   on screen.
5. **Hand-made bones only when placeholder data can't produce the layout** (a map, a
   chart). Then use `Bone` widgets from `skeletonizer` sized from the same constants as
   the real widget, and add a widget test comparing the two sizes.

## Anti-patterns (widgets & assets)

| Don't | Why | Do instead |
|---|---|---|
| `SvgPicture.asset('assets/images/svg/x.svg')` | Bypasses the one place the path is built | `ImageSvg(img: SvgAssets.x)` |
| `Image.network(...)` | No cache, no placeholder, no error/retry | `CachedImage(url)` |
| `CircularProgressIndicator` as a screen's loading state | Layout jumps when data arrives | `AppAsyncView`'s `skeleton:`: the real widgets with placeholder data |
| `state.when(...)` in a screen | A failed refresh wipes the data; skeleton flashes; silent long waits | `AppAsyncView` |
| Hardcoded colour / font / radius in a widget | Breaks dark mode and rebranding | `context.colorScheme.*`, `context.textTheme.*`, `Insets`/`BorderSize` |
| String literal shown to a user | Untranslatable | `context.l10n.<key>`, added to every ARB the app ships |

## See also

- Paged lists: `usePagingControllerEither` + `AppPagedList` —
  [pagination.md](pagination.md).
