import 'dart:async';

import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/widgets/text.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

/// "Updated just now / N minutes ago / N hours ago" for data last loaded at
/// [time], with each language's plural forms. Redraws itself every minute.
///
/// `AppAsyncView` shows it when a refresh failed and older data stays on
/// screen; cached data can pass its own save time.
class LastUpdatedLabel extends StatefulWidget {
  const LastUpdatedLabel(this.time, {super.key});

  final DateTime time;

  /// The text for data loaded at [time], seen at [now].
  static String textFor(BuildContext context, DateTime time, DateTime now) {
    final age = now.difference(time);
    final l10n = context.l10n;
    if (age.inMinutes < 1) return l10n.updatedJustNow;
    if (age.inHours < 1) return l10n.updatedMinutesAgo(age.inMinutes);
    return l10n.updatedHoursAgo(age.inHours);
  }

  @override
  State<LastUpdatedLabel> createState() => _LastUpdatedLabelState();
}

class _LastUpdatedLabelState extends State<LastUpdatedLabel> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(Time.ageTick, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomText(
      LastUpdatedLabel.textFor(context, widget.time, clock.now()),
      style: context.textTheme.labelSmall?.copyWith(
        color: context.colorScheme.onSurfaceVariant,
      ),
      textAlign: TextAlign.center,
    );
  }
}
