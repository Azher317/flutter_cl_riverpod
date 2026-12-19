import 'package:app/core/feedback/app_haptics.dart';
import 'package:app/core/widgets/text.dart';
import 'package:flutter/material.dart';

/// The app's on/off switch: the platform's own control (an iOS switch on
/// iPhone and iPad, Material 3 elsewhere), since iOS users expect theirs.
/// Colours come from `switchTheme`. Plays a `selection` haptic on change.
///
/// With [label] it is a whole row (the label is the tap target and is read
/// with the switch); without it, just the switch for a row that already has
/// its own text.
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

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged == null ? null : _changed;
    final label = this.label;
    if (label == null) {
      return Switch.adaptive(value: value, onChanged: onChanged);
    }
    final subtitle = this.subtitle;
    return SwitchListTile.adaptive(
      value: value,
      onChanged: onChanged,
      title: CustomText(label),
      subtitle: subtitle == null ? null : CustomText(subtitle),
    );
  }
}
