// Rules for search (.claude/rules/pagination.md): a query is sent 300 ms after
// typing stops, trimmed but otherwise as typed (Arabic spelling is normalised
// only on the device, or when ApiEnvelope.normalizeSearchQuery is on); a new
// query cancels the request before it, so an
// old answer can never replace a newer one; a search that finds nothing says
// what was searched and offers Clear (no Retry: nothing failed).
import 'dart:async';

import 'package:app/core/l10n/app_locale.dart';
import 'package:app/core/l10n/generated/app_localizations.dart';
import 'package:app/core/network/paginated.dart';
import 'package:app/core/pagination/pagination_controller.dart';
import 'package:app/core/storage/shared_preferences_provider.dart';
import 'package:app/core/usecase/cancellation.dart';
import 'package:app/core/widgets/overlay/paginated_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

class _Page implements Paginated<String> {
  _Page(this.result);

  @override
  final List<String> result;

  @override
  int get total => result.length;
}

/// One request the sheet made: the query it carried and its token.
class _Request {
  _Request(this.query, this.token);

  final String query;
  final Cancellation token;
  final answer = Completer<Paginated<String>>();
}

final _l10n = lookupAppLocalizations(appDefaultLocale);

void main() {
  late List<_Request> requests;
  late List<String> sent;

  Future<void> pumpSheet(WidgetTester tester) async {
    requests = [];
    sent = [];
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await pumpApp(
      tester,
      HookBuilder(
        builder: (context) {
          final query = useRef('');
          final controller = usePagingController<String>(
            listen: (_, token) {
              final r = _Request(query.value, token);
              requests.add(r);
              return r.answer.future;
            },
          );
          return PaginatedBottomSheet<String>(
            titleText: 'Cities',
            pagingController: controller,
            labelBuilder: (city) => city,
            onSearch: (q) {
              sent.add(q);
              query.value = q;
            },
            onSelect: (_) {},
          );
        },
      ),
      size: const Size(400, 800),
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('a query is sent 300 ms after typing stops, as typed', (
    tester,
  ) async {
    await pumpSheet(tester);
    requests.single.answer.complete(_Page(const ['Basra']));
    await settle(tester);

    await tester.enterText(find.byType(TextField), ' مدرسة ');
    await tester.pump(); // The field's text reaches the hook.
    await tester.pump(const Duration(milliseconds: 299));
    expect(sent, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(sent, ['مدرسة']);
    expect(requests.last.query, 'مدرسة');
    requests.last.answer.complete(_Page(const ['x']));
    await settle(tester);
  });

  testWidgets('a new query cancels the old request: its late answer never '
      'replaces the newer one', (tester) async {
    await pumpSheet(tester);
    requests.single.answer.complete(_Page(const ['Basra']));
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'old');
    await tester.pump(); // The field's text reaches the hook.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    final old = requests.last;
    expect(old.query, 'old');

    await tester.enterText(find.byType(TextField), 'new');
    await tester.pump(); // The field's text reaches the hook.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    final fresh = requests.last;
    expect(fresh.query, 'new');
    expect(old.token.isCancelled, isTrue);
    expect(fresh.token.isCancelled, isFalse);

    // The newer answer comes first, the old one after it.
    fresh.answer.complete(_Page(const ['New city']));
    await settle(tester);
    old.answer.complete(_Page(const ['Old city']));
    await settle(tester);

    expect(find.text('New city'), findsOneWidget);
    expect(find.text('Old city'), findsNothing);
  });

  testWidgets('a search that finds nothing says what was searched, and Clear '
      'empties the field', (tester) async {
    await pumpSheet(tester);
    requests.single.answer.complete(_Page(const ['Basra']));
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'Zakho');
    await tester.pump(); // The field's text reaches the hook.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    requests.last.answer.complete(_Page(const []));
    await settle(tester);

    expect(find.text(_l10n.noResultsFor('Zakho')), findsOneWidget);
    expect(find.text(_l10n.retry), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, _l10n.clearSearch));
    await tester.pump();
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    await tester.pump(const Duration(milliseconds: 300));
    requests.last.answer.complete(_Page(const ['Basra']));
    await settle(tester);
  });
}
