import 'package:app/core/l10n/localized_name.dart';
import 'package:app/core/pagination/app_paged_list.dart';
import 'package:app/core/pagination/pagination_controller.dart';
import 'package:app/core/settings/app_settings_provider.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/utils/hooks/use_debounced_search.dart';
import 'package:app/core/widgets/app_list_tile.dart';
import 'package:app/core/widgets/break_line.dart';
import 'package:app/core/widgets/form_fields/app_search_field.dart';
import 'package:app/core/widgets/state_ui/empty_state.dart';
import 'package:app/core/widgets/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class PaginatedBottomSheet<T> extends HookConsumerWidget {
  const PaginatedBottomSheet({
    super.key,
    required this.pagingController,
    required this.onSelect,
    required this.titleText,
    this.onSearch,
    this.labelBuilder,
    this.subtitleBuilder,
    this.leadingBuilder,
    this.onFieldSubmitted,
    this.customItems,
  });
  final AppPagingController<T> pagingController;
  final void Function(T) onSelect;
  final String titleText;

  /// Notified with the search query to send (debounced, trimmed, Arabic
  /// letters normalised: `DebouncedSearch.query`) whenever it settles.
  final void Function(String)? onSearch;

  /// Type-safe row label. Falls back to [localizedName] when omitted.
  final String Function(T)? labelBuilder;
  final Widget Function(T)? subtitleBuilder, leadingBuilder;
  final List<Widget>? customItems;
  final void Function(String)? onFieldSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.read(settingsProvider).localeCode ?? 'en';
    final search = useDebouncedSearch();
    final isFirstRun = useRef(true);

    // Start again from page 1 whenever the normalised query settles; the
    // controller cancels the request still running, so an older answer never
    // replaces this one. Skip the initial run: the list already loads the
    // first page on mount.
    useEffect(() {
      if (isFirstRun.value) {
        isFirstRun.value = false;
      } else {
        onSearch?.call(search.debounced);
        pagingController.refresh();
      }
      return null;
    }, [search.debounced]);

    String labelOf(T item) =>
        labelBuilder?.call(item) ?? localizedName(item, settings);

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: ClipRRect(
        // borderRadius: AppShapes.overlayTop,
        child: Scaffold(
          extendBody: true,
          extendBodyBehindAppBar: true,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: Insets.medium),
              const BreakLine(),
              const SizedBox(height: Insets.medium),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Insets.medium),
                child: CustomText(
                  titleText,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: Insets.medium),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: context.colorScheme.outline,
                      width: 0.5,
                    ),
                    color: context.colorScheme.surfaceContainerLowest,
                    // borderRadius: AppShapes.overlayTop,
                  ),
                  padding: Insets.mediumAll,
                  child: Column(
                    spacing: Insets.medium,
                    children: [
                      AppSearchField(
                        controller: search.controller,
                        hint: context.l10n.search,
                        onSubmitted: onFieldSubmitted,
                      ),
                      ...?customItems,
                      if (customItems != null) const Divider(),
                      Expanded(
                        child: AppPagedList<T>(
                          controller: pagingController,
                          separatorBuilder: (_, _) => const Divider(),
                          empty: search.debounced.trim().isEmpty
                              ? null
                              : (context) => EmptyState.noResults(
                                  context,
                                  query: search.debounced.trim(),
                                  onClear: search.controller.clear,
                                ),
                          // RepaintBoundary isolates each row so scrolling
                          // doesn't force siblings to repaint. No itemExtent:
                          // subtitle/leading are optional per item, so rows
                          // differ in height.
                          itemBuilder: (context, item, index) =>
                              RepaintBoundary(
                                // Picking closes the sheet; no further page, so
                                // no chevron.
                                child: AppListTile(
                                  title: CustomText(labelOf(item)),
                                  subtitle: subtitleBuilder?.call(item),
                                  leading: leadingBuilder?.call(item),
                                  onTap: () => onSelect(item),
                                  chevron: false,
                                ),
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
