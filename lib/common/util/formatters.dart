import 'package:material_ui/material_ui.dart';

import '../resource/resources.dart';

extension FormattersX on BuildContext {
  String formatDate(DateTime date) => DateFormat.yMMMd(locale.toString()).format(date);

  String formatUsd(num amount) => NumberFormat.currency(
    locale: locale.toString(),
    symbol: r'$',
    decimalDigits: 0,
  ).format(amount);
}
