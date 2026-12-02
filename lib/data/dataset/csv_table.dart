import 'package:csv/csv.dart';

class CsvTable {
  const CsvTable({required this.headers, required this.rows});

  final List<String> headers;

  /// Each row keyed by header. Missing trailing cells are empty strings.
  final List<Map<String, String>> rows;

  static final _csv = Csv(autoDetect: false, skipEmptyLines: true);

  static CsvTable parse(String text) {
    // A UTF-8 BOM would otherwise end up in the first header name.
    final input = text.startsWith('﻿') ? text.substring(1) : text;
    final raw = _csv.decode(input);
    if (raw.isEmpty) return const CsvTable(headers: [], rows: []);

    final headers = raw.first.map((cell) => '$cell'.trim()).toList();
    final rows = <Map<String, String>>[];
    for (final line in raw.skip(1)) {
      if (line.length == 1 && '${line.first}'.isEmpty) continue;
      final row = <String, String>{};
      for (var i = 0; i < headers.length; i++) {
        row[headers[i]] = i < line.length ? '${line[i]}' : '';
      }
      rows.add(row);
    }
    return CsvTable(headers: headers, rows: rows);
  }
}
