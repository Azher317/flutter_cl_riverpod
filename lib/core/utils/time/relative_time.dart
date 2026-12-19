import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/widgets.dart';

/// "قبل 5 دقائق", "5 minutes ago", "5 خولەک لەمەوبەر": how long ago [time]
/// was, seen at [now], in the app's language with its plural forms. The one
/// wording for every "ago" in the app: `LastUpdatedLabel` says "Updated"
/// around it.
///
/// Under a minute (or a clock a little ahead): just now; then minutes and
/// hours while under 24 hours. From 24 hours on it counts **calendar days**
/// between the two dates on the phone's clock (its time zone): 1 is
/// yesterday, N is N days. So something from 06:00 two days back, seen at
/// 08:00 (26 hours), is "2 days ago", the way people read "yesterday".
/// Shown as written, never upper-cased.
abstract final class RelativeTime {
  /// Turns an instant into the phone's wall-clock time. Tests swap it to
  /// play a given time zone; the app always uses the phone's own.
  @visibleForTesting
  static DateTime Function(DateTime instant) toLocal = _phoneLocal;

  static DateTime _phoneLocal(DateTime instant) => instant.toLocal();

  static String of(BuildContext context, DateTime time, DateTime now) {
    final l10n = context.l10n;
    final age = now.difference(time);
    if (age.inMinutes < 1) return l10n.timeAgoJustNow;
    if (age.inHours < 1) return l10n.timeAgoMinutes(age.inMinutes);
    if (age.inHours < 24) return l10n.timeAgoHours(age.inHours);
    final days = calendarDaysBetween(toLocal(time), toLocal(now));
    if (days <= 1) return l10n.timeAgoYesterday;
    return l10n.timeAgoDays(days);
  }

  /// Whole calendar days from [from]'s date to [to]'s date, both read as
  /// wall-clock dates. Counted on UTC dates, so a 23- or 25-hour day around
  /// a DST change still counts as one.
  static int calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}
