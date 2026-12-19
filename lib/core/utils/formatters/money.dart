import 'package:app/core/utils/extensions/common_extensions.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The one way the app shows money: Iraqi dinars, whole (the dinar has no
/// coins in use), thousands grouped, Western digits, and the currency on the
/// language's side: `1,500,000 د.ع` in Arabic and Kurdish, `IQD 1,500,000`
/// in English (decided 2026-12-19). `bin/check_arch.sh` blocks intl's
/// currency formats elsewhere.
extension MoneyX on BuildContext {
  /// [amount] in Iraqi dinars, rounded to a whole dinar.
  String iqd(num amount) => l10n.moneyIqd(IqdAmount.grouped(amount));
}

abstract final class IqdAmount {
  static final NumberFormat _grouped = NumberFormat('#,##0', 'en');

  /// `1,500,000`, `-2,500`: the number alone, wrapped in a left-to-right
  /// isolate (U+2066 … U+2069) so in Arabic text the minus stays in front
  /// and the groups keep their order.
  static String grouped(num amount) =>
      '\u2066${_grouped.format(amount.round())}\u2069';
}
