import 'package:app/core/errors/failures.dart';
import 'package:app/core/pagination/pagination_controller.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/app_list_tile.dart';
import 'package:app/core/widgets/state_ui/app_skeleton.dart';
import 'package:app/core/widgets/state_ui/default_error_widget.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/core/widgets/state_ui/offline_banner.dart';
import 'package:app/core/widgets/text.dart';
import 'package:flutter/material.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// How many skeleton rows the first page shows: about one phone screen.
const int defaultSkeletonRows = 8;

Widget _pageLoader(BuildContext context) => const Center(
  child: Padding(
    padding: Insets.mediumAll,
    child: CircularProgressIndicator.adaptive(),
  ),
);

/// The generic skeleton row: a list row's shape with bone text.
Widget _genericSkeletonRow(BuildContext context) => AppListTile(
  title: CustomText(BoneMock.name),
  subtitle: CustomText(BoneMock.words(4)),
  chevron: false,
);

/// The failure (or thrown object) behind a page's error.
Object _cause(Object error) => error is PageLoadError ? error.cause : error;

extension PagingListDelegateX<ItemType> on PagingController<int, ItemType> {
  /// The app's states of a paged list. `AppPagedList` uses it; call it
  /// yourself only for a grid or sliver layout.
  ///
  /// | State | Shown |
  /// |---|---|
  /// | first page loading | [skeletonRow] (the real row over placeholder data) × [skeletonCount] in `AppSkeleton`; default a generic row |
  /// | first page failed | [DefaultErrorWidget]: the failure's own message (or [errorTitle]) + Retry |
  /// | first page empty | [empty] (default "No items found"), never Retry: nothing failed |
  /// | next page loading | a small spinner row |
  /// | next page failed | one row: the failure's message + Retry; the rows stay |
  /// | no more pages | one short "That's everything" line |
  PagedChildBuilderDelegate<ItemType> defaultListDelegate({
    required BuildContext context,
    required ItemWidgetBuilder<ItemType> itemBuilder,
    WidgetBuilder? skeletonRow,
    int skeletonCount = defaultSkeletonRows,
    Widget? skeletonSeparator,
    EmptyState Function(BuildContext context)? empty,
    String? errorTitle,
  }) {
    final reduceMotion = context.reduceMotion;
    return PagedChildBuilderDelegate<ItemType>(
      itemBuilder: itemBuilder,
      animateTransitions: !reduceMotion,
      transitionDuration: reduceMotion ? Duration.zero : Time.small,
      firstPageProgressIndicatorBuilder: (context) {
        final row = skeletonRow ?? _genericSkeletonRow;
        return AppSkeleton(
          enabled: true,
          child: Column(
            children: [
              for (var i = 0; i < skeletonCount; i++) ...[
                if (i > 0 && skeletonSeparator != null) skeletonSeparator,
                row(context),
              ],
            ],
          ),
        );
      },
      firstPageErrorIndicatorBuilder: (context, error) => DefaultErrorWidget(
        _cause(error),
        StackTrace.empty,
        title: errorTitle,
        onRetry: refresh,
      ),
      newPageErrorIndicatorBuilder: (context, error) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Insets.medium),
        child: Row(
          children: [
            Expanded(
              child: CustomText(
                DefaultErrorWidget.messageFor(context, _cause(error)),
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.error,
                ),
              ),
            ),
            const SizedBox(width: Insets.small),
            TextButton(
              // At least 48 × 48 dp to tap.
              style: TextButton.styleFrom(
                minimumSize: const Size.square(kMinInteractiveDimension),
              ),
              // A no-connection error checks the server once first
              // (DefaultErrorWidget does the same).
              onPressed: () async {
                if (_cause(error) is NetworkFailure) {
                  await OfflineBanner.recheck(context);
                }
                fetchNextPage();
              },
              child: Text(context.l10n.retry),
            ),
          ],
        ),
      ),
      newPageProgressIndicatorBuilder: _pageLoader,
      noItemsFoundIndicatorBuilder: (context) =>
          empty?.call(context) ??
          EmptyState(title: context.l10n.noItemsFoundError),
      noMoreItemsIndicatorBuilder: (context) => Padding(
        padding: Insets.mediumAll,
        child: CustomText(
          context.l10n.listEnd,
          textAlign: TextAlign.center,
          // bodyMedium: at 12 px, Arabic's thin strokes in a muted colour
          // fell under 4.5:1 on screen (contrast sweep, UX step 9).
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
