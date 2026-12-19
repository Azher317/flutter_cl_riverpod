import 'package:app/core/theme/component_themes.dart';
import 'package:app/core/utils/constants/route_names.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum LeadingButton { flatIcon, elevatedIcon }

const double _leadingWidth = Insets.small + 48 + Insets.small;

AppBar customAppBar(
  BuildContext context, {
  Widget? title,
  List<Widget>? actions,
  required LeadingButton leading,
  EdgeInsets? padding,
}) {
  return AppBar(
    clipBehavior: Clip.none,
    forceMaterialTransparency: true,
    // Room for a 48 × 48 tap area after the start margin.
    leadingWidth: _leadingWidth,
    leading: Padding(
      padding:
          padding ?? const EdgeInsetsDirectional.only(start: Insets.small),
      child: Center(child: _leadingButton(context, leading)),
    ),
    title: title,
    centerTitle: true,
    actions: actions,
  );
}

Widget _leadingButton(BuildContext context, LeadingButton leading) {
  final isElevated = leading == LeadingButton.elevatedIcon;

  return IconButton(
    // "Back", read out by screen readers and shown on long press.
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    style: IconButton.styleFrom(
      // The elevated disc is drawn 45 wide; the tap area stays 48.
      fixedSize: isElevated ? const Size(45, 45) : null,
      tapTargetSize: MaterialTapTargetSize.padded,
      backgroundColor: isElevated ? context.colorScheme.secondary : null,
      foregroundColor: isElevated ? context.colorScheme.onSurface : null,
      shape: const CircleBorder(),
    ).copyWith(overlayColor: AppStateLayers.of(context.colorScheme.primary)),
    onPressed: () => _onBack(context),
    // The platform's own back arrow: the chevron on iPhone and iPad, the
    // arrow elsewhere. Both mirror in right-to-left languages.
    icon: Icon(Icons.adaptive.arrow_back, size: isElevated ? 20 : 18),
  );
}

void _onBack(BuildContext context) {
  if (context.canPop()) {
    // maybePop, not pop: a form's UnsavedChangesScope gets to ask first,
    // the same as for the system back.
    Navigator.of(context).maybePop();
  } else {
    context.go(RouteNames.home);
  }
}
