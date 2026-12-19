// "Yesterday" is the calendar day before, on the phone's clock (UX step 9,
// decided 2026-12-19): people read it that way, not as "24 to 47 hours ago".
// Under 24 hours the age stays in minutes and hours; from 24 hours on it is
// the number of calendar days between the two local dates. Zones are played
// by swapping RelativeTime.toLocal for a fixed-rule converter, so the tests
// don't depend on the machine's own zone.
import 'package:app/core/utils/time/relative_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

Future<BuildContext> _english(WidgetTester tester) async {
  late BuildContext context;
  await pumpApp(
    tester,
    Builder(
      builder: (c) {
        context = c;
        return const SizedBox();
      },
    ),
    locale: const Locale('en'),
  );
  return context;
}

/// Wall-clock time in Asia/Baghdad: UTC+3 all year, no DST.
DateTime _baghdad(DateTime instant) =>
    instant.toUtc().add(const Duration(hours: 3));

/// Wall-clock time in America/New_York for 2026: EDT (UTC−4) from
/// 8 March 07:00 UTC to 1 November 06:00 UTC, EST (UTC−5) otherwise.
DateTime _newYork(DateTime instant) {
  final utc = instant.toUtc();
  final summer =
      !utc.isBefore(DateTime.utc(2026, 3, 8, 7)) &&
      utc.isBefore(DateTime.utc(2026, 11, 1, 6));
  return utc.add(Duration(hours: summer ? -4 : -5));
}

void main() {
  tearDown(() => RelativeTime.toLocal = (t) => t.toLocal());

  group('on the phone clock', () {
    testWidgets('23:00 last night seen at 08:00 is 9 hours ago', (
      tester,
    ) async {
      final context = await _english(tester);
      expect(
        RelativeTime.of(
          context,
          DateTime(2026, 12, 18, 23),
          DateTime(2026, 12, 19, 8),
        ),
        '9 hours ago',
      );
    });

    testWidgets('23:00 on the 17th seen at 01:00 on the 19th (26 h, two '
        'midnights) is 2 days ago, not yesterday', (tester) async {
      final context = await _english(tester);
      expect(
        RelativeTime.of(
          context,
          DateTime(2026, 12, 17, 23),
          DateTime(2026, 12, 19, 1),
        ),
        '2 days ago',
      );
    });

    testWidgets('at 00:01: 23:59 a minute before midnight is minutes ago, '
        '00:00 the day before is yesterday, 23:59 two days back is 2 days', (
      tester,
    ) async {
      final context = await _english(tester);
      final now = DateTime(2026, 12, 19, 0, 1);
      expect(
        RelativeTime.of(context, DateTime(2026, 12, 18, 23, 59), now),
        '2 minutes ago',
      );
      expect(
        RelativeTime.of(context, DateTime(2026, 12, 18), now),
        'yesterday',
      );
      expect(
        RelativeTime.of(context, DateTime(2026, 12, 17, 23, 59), now),
        '2 days ago',
      );
    });

    testWidgets('23:59 seen at 23:59 the next day (exactly 24 h) is '
        'yesterday', (tester) async {
      final context = await _english(tester);
      expect(
        RelativeTime.of(
          context,
          DateTime(2026, 12, 18, 23, 59),
          DateTime(2026, 12, 19, 23, 59),
        ),
        'yesterday',
      );
    });
  });

  group('in a time zone', () {
    testWidgets('Asia/Baghdad (no DST): 00:30 local is yesterday at 08:00 '
        'next day, though in UTC it is two dates back', (tester) async {
      final context = await _english(tester);
      RelativeTime.toLocal = _baghdad;
      // 17 Dec 21:30 UTC = 18 Dec 00:30 Baghdad; 19 Dec 05:00 UTC = 08:00.
      expect(
        RelativeTime.of(
          context,
          DateTime.utc(2026, 12, 17, 21, 30),
          DateTime.utc(2026, 12, 19, 5),
        ),
        'yesterday',
      );
    });

    testWidgets('America/New_York across the spring DST change: 23:30 on '
        '7 March seen at 00:30 on 9 March (24 h) is 2 days ago', (
      tester,
    ) async {
      final context = await _english(tester);
      RelativeTime.toLocal = _newYork;
      // 8 Mar 04:30 UTC = 7 Mar 23:30 EST; 9 Mar 04:30 UTC = 9 Mar 00:30 EDT.
      expect(
        RelativeTime.of(
          context,
          DateTime.utc(2026, 3, 8, 4, 30),
          DateTime.utc(2026, 3, 9, 4, 30),
        ),
        '2 days ago',
      );
    });

    testWidgets('America/New_York across the autumn DST change: 00:30 on '
        '31 Oct seen at 23:30 on 1 Nov (48 h) is yesterday', (tester) async {
      final context = await _english(tester);
      RelativeTime.toLocal = _newYork;
      // 31 Oct 04:30 UTC = 00:30 EDT; 2 Nov 04:30 UTC = 1 Nov 23:30 EST.
      expect(
        RelativeTime.of(
          context,
          DateTime.utc(2026, 10, 31, 4, 30),
          DateTime.utc(2026, 11, 2, 4, 30),
        ),
        'yesterday',
      );
    });
  });

  test('a 23-hour DST day still counts as one calendar day', () {
    // Local dates; on a machine in a DST zone the day between is 23 hours.
    expect(
      RelativeTime.calendarDaysBetween(
        DateTime(2026, 3, 7, 12),
        DateTime(2026, 3, 9, 12),
      ),
      2,
    );
    expect(
      RelativeTime.calendarDaysBetween(
        DateTime(2026, 3, 8),
        DateTime(2026, 3, 9),
      ),
      1,
    );
  });
}
