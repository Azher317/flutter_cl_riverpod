import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/push_guard.dart';
import 'package:flutter/material.dart';

/// The app's list row: a [ListTile] (styled by `listTileTheme`) that shows a
/// trailing chevron when it can be tapped, so a tappable row looks tappable.
///
/// The chevron shows when [onTap] is set, [trailing] is null and [chevron] is
/// true. It points to the end side: right in LTR, left in RTL
/// ([Icons.chevron_right] mirrors itself). Pass `chevron: false` for a row
/// whose tap does not open anything further, such as an option in a picker.
/// Its tap ripple shows on any background, also inside a coloured box.
/// One push per tap ([PushGuard]): a quick double tap opens one screen.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.chevron = true,
    this.enabled = true,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;

  /// The row's own end widget; when set, no chevron is added.
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Whether a tappable row without [trailing] shows the chevron.
  final bool chevron;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final showChevron = chevron && onTap != null && trailing == null;

    // Its own see-through Material, so the ripple shows on a coloured parent
    // (the picker sheet's box) instead of being painted underneath it.
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        title: title,
        subtitle: subtitle,
        leading: leading,
        trailing: showChevron
            ? Icon(
                Icons.chevron_right,
                size: IconSize.medium,
                color: context.colorScheme.onSurfaceVariant,
              )
            : trailing,
        onTap: switch (onTap) {
          final tap? => () => PushGuard.run(context, tap),
          null => null,
        },
        enabled: enabled,
      ),
    );
  }
}
