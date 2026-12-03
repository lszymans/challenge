import '../data_source.dart';

/// What was found in one uploaded file.
class SourceReport {
  const SourceReport({
    required this.source,
    required this.fileName,
    required this.rowCount,
    required this.skippedRows,
    required this.latestDate,
    this.earliestDate,
    required this.warnings,
  });

  factory SourceReport.fromJson(DataSource source, Map<String, dynamic> json) {
    return SourceReport(
      source: source,
      fileName: json['file_name'] as String? ?? source.fileName,
      rowCount: (json['row_count'] as num?)?.toInt() ?? 0,
      skippedRows: (json['skipped_rows'] as num?)?.toInt() ?? 0,
      latestDate: DateTime.tryParse(json['latest_date'] as String? ?? ''),
      earliestDate: DateTime.tryParse(json['earliest_date'] as String? ?? ''),
      warnings: (json['warnings'] as List<dynamic>? ?? const []).map((e) => '$e').toList(),
    );
  }

  static const maxStoredWarnings = 20;

  final DataSource source;
  final String fileName;
  final int rowCount;
  final int skippedRows;
  final DateTime? latestDate;

  /// Null for exports stored before the earliest date was recorded.
  final DateTime? earliestDate;
  final List<String> warnings;

  Map<String, dynamic> toJson() => {
    'file_name': fileName,
    'row_count': rowCount,
    'skipped_rows': skippedRows,
    'latest_date': latestDate?.toIso8601String().substring(0, 10),
    'earliest_date': earliestDate?.toIso8601String().substring(0, 10),
    'warnings': warnings.take(maxStoredWarnings).toList(),
  };
}
