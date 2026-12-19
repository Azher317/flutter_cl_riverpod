// Money is Iraqi dinars, shown one way (decided 2026-12-19): whole dinars,
// thousands grouped with Western digits, "د.ع" after the number in Arabic
// and Kurdish, "IQD" before it in English, and the number kept left to
// right inside Arabic text (a minus stays in front).
import 'package:app/core/utils/formatters/money.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _lri = '\u2066';
const _pdi = '\u2069';

void main() {
  Future<BuildContext> contextIn(WidgetTester tester, String lang) async {
    late BuildContext context;
    await pumpApp(
      tester,
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
      locale: Locale(lang),
    );
    return context;
  }

  testWidgets('Arabic: 0, 1,000, 1,500,000 and a negative', (tester) async {
    final c = await contextIn(tester, 'ar');
    expect(c.iqd(0), '${_lri}0$_pdi د.ع');
    expect(c.iqd(1000), '${_lri}1,000$_pdi د.ع');
    expect(c.iqd(1500000), '${_lri}1,500,000$_pdi د.ع');
    expect(c.iqd(-2500), '$_lri-2,500$_pdi د.ع');
  });

  testWidgets('Kurdish: the same, after the number', (tester) async {
    final c = await contextIn(tester, 'ku');
    expect(c.iqd(1500000), '${_lri}1,500,000$_pdi د.ع');
    expect(c.iqd(-2500), '$_lri-2,500$_pdi د.ع');
  });

  testWidgets('English: IQD before the number', (tester) async {
    final c = await contextIn(tester, 'en');
    expect(c.iqd(0), 'IQD ${_lri}0$_pdi');
    expect(c.iqd(1000), 'IQD ${_lri}1,000$_pdi');
    expect(c.iqd(1500000), 'IQD ${_lri}1,500,000$_pdi');
    expect(c.iqd(-2500), 'IQD $_lri-2,500$_pdi');
  });

  testWidgets('no decimals: a fraction rounds to a whole dinar', (
    tester,
  ) async {
    final c = await contextIn(tester, 'en');
    expect(c.iqd(1499.6), 'IQD ${_lri}1,500$_pdi');
    expect(c.iqd(250.4), 'IQD ${_lri}250$_pdi');
  });

  testWidgets('in an Arabic line, the minus is drawn before the digits', (
    tester,
  ) async {
    final c = await contextIn(tester, 'ar');
    final painter = TextPainter(
      text: TextSpan(text: c.iqd(-2500), style: const TextStyle(fontSize: 10)),
      textDirection: TextDirection.rtl,
    )..layout();
    addTearDown(painter.dispose);
    final text = c.iqd(-2500);
    double xOf(String ch) => painter
        .getBoxesForSelection(
          TextSelection(
            baseOffset: text.indexOf(ch),
            extentOffset: text.indexOf(ch) + 1,
          ),
        )
        .first
        .left;
    // Visually: "-2,500" reads left to right, the minus left of the 2.
    expect(xOf('-'), lessThan(xOf('2')));
    expect(xOf('2'), lessThan(xOf('5')));
  });
}
