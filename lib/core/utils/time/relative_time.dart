import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/widgets.dart';

/// "قبل 5 دقائق", "5 minutes ago", "5 خولەک لەمەوبەر": how long ago [time]
/// was, seen at [now], in the app's language with its plural forms. The one
/// wording for every "ago" in the app: `LastUpdatedLabel` says "Updated"
/// around it.
///
/// Under a minute (or a clock a little ahead): just now; then minutes,
/// hours, and from 24 hours on: yesterday, then N days. Shown as written,
/// never upper-cased.
abstract final class RelativeTime {
  static String of(BuildContext context, DateTime time, DateTime now) {
    final l10n = context.l10n;
    final age = now.difference(time);
    if (age.inMinutes < 1) return l10n.timeAgoJustNow;
    if (age.inHours < 1) return l10n.timeAgoMinutes(age.inMinutes);
    if (age.inDays < 1) return l10n.timeAgoHours(age.inHours);
    if (age.inDays == 1) return l10n.timeAgoYesterday;
    return l10n.timeAgoDays(age.inDays);
  }
}
