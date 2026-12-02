import '../data_source.dart';
import 'source_report.dart';

enum DataExportStatus { complete, partial }

/// One weekly snapshot of the CSV exports (row in `data_exports`).
class DataExport {
  const DataExport({
    required this.id,
    required this.exportDate,
    required this.uploadedBy,
    required this.uploadedAt,
    required this.sources,
    required this.status,
  });

  factory DataExport.fromJson(Map<String, dynamic> json) {
    final rawSources = json['sources'] as Map<String, dynamic>? ?? const {};
    final sources = <DataSource, SourceReport>{};
    for (final entry in rawSources.entries) {
      final source = DataSource.byName(entry.key);
      if (source == null) continue;
      sources[source] = SourceReport.fromJson(source, entry.value as Map<String, dynamic>);
    }
    return DataExport(
      id: json['id'] as String,
      exportDate: DateTime.parse(json['export_date'] as String),
      uploadedBy: json['uploaded_by'] as String,
      uploadedAt: DateTime.parse(json['uploaded_at'] as String).toLocal(),
      sources: sources,
      status: json['status'] == 'complete' ? DataExportStatus.complete : DataExportStatus.partial,
    );
  }

  final String id;

  /// The date the exports were taken; data is "as of" this date.
  final DateTime exportDate;
  final String uploadedBy;
  final DateTime uploadedAt;
  final Map<DataSource, SourceReport> sources;
  final DataExportStatus status;

  Set<DataSource> get missingSources => DataSource.values.toSet().difference(sources.keys.toSet());

  static String storagePath(String exportId, DataSource source) => '$exportId/${source.fileName}';
}
