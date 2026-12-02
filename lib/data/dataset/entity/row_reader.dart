/// Typed access to one CSV row. Required values that are missing or malformed throw a
/// [FormatException] so the parser can skip the row and report it; optional values return null.
class RowReader {
  const RowReader(this.row);

  final Map<String, String> row;

  String raw(String column) => (row[column] ?? '').trim();

  String str(String column) {
    final value = raw(column);
    if (value.isEmpty) throw FormatException('missing $column');
    return value;
  }

  String? strOrNull(String column) {
    final value = raw(column);
    return value.isEmpty ? null : value;
  }

  int integer(String column) {
    final value = num.tryParse(str(column));
    if (value == null) throw FormatException('$column is not a number: "${raw(column)}"');
    return value.round();
  }

  int? integerOrNull(String column) => num.tryParse(raw(column))?.round();

  double decimal(String column) {
    final value = double.tryParse(str(column));
    if (value == null) throw FormatException('$column is not a number: "${raw(column)}"');
    return value;
  }

  double? decimalOrNull(String column) => double.tryParse(raw(column));

  DateTime date(String column) {
    final value = parseDate(str(column));
    if (value == null) throw FormatException('$column is not a date: "${raw(column)}"');
    return value;
  }

  DateTime? dateOrNull(String column) => parseDate(raw(column));

  /// `yes`/`no` flags in the usage export.
  bool yesNo(String column) => raw(column).toLowerCase() == 'yes';

  /// Accepts `yyyy-MM-dd`, `yyyy-MM-dd HH:mm` and `yyyy-MM` (first day of the month). Times are
  /// kept as wall-clock values; the exports state they are US Central.
  static DateTime? parseDate(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{2}$').hasMatch(text)) return DateTime.tryParse('$text-01');
    return DateTime.tryParse(text.replaceFirst(' ', 'T'));
  }
}
