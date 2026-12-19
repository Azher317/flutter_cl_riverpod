import 'package:app/core/feedback/app_haptics.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/text.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// The app's on/off switch: the platform's own control (the iOS switch on
/// iPhone and iPad, in the brand colour; Material 3's elsewhere, styled by
/// `switchTheme`), since iOS users expect theirs. Plays a `selection`
/// haptic on change.
///
/// With [label] it is a whole row: the label is part of the tap target and
/// is read out with the switch's state; without it, just the switch for a
/// row that already has its own text.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.subtitle,
  });

  final bool value;

  /// `null` disables the switch.
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? subtitle;

  void _changed(bool on) {
    AppHaptics.selection();
    onChanged?.call(on);
  }

  Widget _switch(BuildContext context) {
    final onChanged = this.onChanged == null ? null : _changed;
    return switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => CupertinoSwitch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: context.colorScheme.primary,
      ),
      _ => Switch(value: value, onChanged: onChanged),
    };
  }

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    if (label == null) return _switch(context);
    final subtitle = this.subtitle;
    return MergeSemantics(
      child: ListTile(
        title: CustomText(label),
        subtitle: subtitle == null ? null : CustomText(subtitle),
        trailing: _switch(context),
        enabled: onChanged != null,
        onTap: onChanged == null ? null : () => _changed(!value),
      ),
    );
  }
}
