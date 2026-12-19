import 'dart:async';

import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:app/core/utils/extensions/theme_extentions.dart';
import 'package:app/core/utils/time/relative_time.dart';
import 'package:app/core/widgets/text.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

/// "Updated just now / N minutes ago / N hours ago / yesterday / N days ago"
/// for data last loaded at [time]: "Updated" around [RelativeTime]'s words,
/// so the two never disagree. Redraws itself every minute.
///
/// `AppAsyncView` shows it when a refresh failed and older data stays on
/// screen; cached data can pass its own save time.
class LastUpdatedLabel extends StatefulWidget {
  const LastUpdatedLabel(this.time, {super.key});

  final DateTime time;

  /// The text for data loaded at [time], seen at [now].
  static String textFor(BuildContext context, DateTime time, DateTime now) =>
      context.l10n.updatedAgo(RelativeTime.of(context, time, now));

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
      // bodySmall (12), the theme's smallest text size, never labelSmall
      // (10): onSurfaceVariant is 8.9:1 (light) and 10.9:1 (dark) on the
      // surface, but 10 px Arabic glyphs are mostly blended edge pixels, which
      // measured 3.8:1 on Linux.
      style: context.textTheme.bodySmall?.copyWith(
        color: context.colorScheme.onSurfaceVariant,
      ),
      textAlign: TextAlign.center,
    );
  }
}
