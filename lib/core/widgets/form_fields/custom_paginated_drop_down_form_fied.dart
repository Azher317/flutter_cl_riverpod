import 'package:app/core/l10n/localized_name.dart';
import 'package:app/core/pagination/pagination_controller.dart';
import 'package:app/core/settings/app_settings_provider.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/widgets/form_fields/custom_text_form_field.dart';
import 'package:app/core/widgets/overlay/custom_modal_bottom_sheet.dart';
import 'package:app/core/widgets/overlay/paginated_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class CustomPaginatedDropdownFormField<T> extends HookConsumerWidget {
  const CustomPaginatedDropdownFormField({
    super.key,
    required this.pagingController,
    required this.hintText,
    required this.valueNotifier,
    this.labelText,
    this.onSelect,
    this.onSearch,
    this.prefixIcon,
    this.validator,
    this.labelBuilder,
    this.subtitleBuilder,
    this.leadingBuilder,
    this.customItems,
    this.onFieldSubmitted,
  });
  final AppPagingController<T> pagingController;
  final String hintText;
  final String? labelText;
  final ValueNotifier<T?> valueNotifier;
  final void Function(T?)? onSelect;
  final void Function(String)? onSearch;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;

  /// Type-safe display label. Falls back to [localizedName] when omitted.
  final String Function(T)? labelBuilder;
  final Widget Function(T)? subtitleBuilder, leadingBuilder;
  final List<Widget>? customItems;
  final void Function(String)? onFieldSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.read(settingsProvider).localeCode ?? 'en';

    String labelOf(T item) =>
        labelBuilder?.call(item) ?? localizedName(item, settings);

    final value = useValueListenable(valueNotifier);
    final textEditingController = useTextEditingController(
      text: value == null ? '' : labelOf(value),
    );

    // Keep the field text in step with the selection, from the notifier's
    // own listener: setting it during build would rebuild the Form mid-build.
    useEffect(() {
      void sync() {
        final selected = valueNotifier.value;
        textEditingController.text = selected == null ? '' : labelOf(selected);
      }

      valueNotifier.addListener(sync);
      return () => valueNotifier.removeListener(sync);
    }, [valueNotifier]);

    return CustomTextFormField(
      fillColor: Colors.transparent,
      prefixIcon: prefixIcon,
      controller: textEditingController,
      hintText: hintText,
      labelText: labelText,
      suffixIcon: value == null
          ? const Icon(Icons.keyboard_arrow_down_outlined)
          : IconButton(
              onPressed: () {
                valueNotifier.value = null;
                onSelect?.call(null);
              },
              icon: const Icon(Icons.close),
            ),
      validator: validator,
      onTap: () async {
        await customModalBottomSheet<void>(
          context,
          child: PaginatedBottomSheet<T>(
            titleText: '${context.l10n.select} ${labelText ?? hintText}',
            pagingController: pagingController,
            onSearch: onSearch,
            customItems: customItems,
            onFieldSubmitted: onFieldSubmitted,
            labelBuilder: labelBuilder,
            onSelect: (selected) {
              valueNotifier.value = selected;
              onSelect?.call(selected);
              GoRouter.of(context).pop();
            },
            subtitleBuilder: subtitleBuilder,
            leadingBuilder: leadingBuilder,
          ),
        );
      },
      readOnly: true,
    );
  }
}
