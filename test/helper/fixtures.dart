import 'dart:io';

import 'package:challenge/data/dataset/data_source.dart';
import 'package:challenge/data/dataset/dataset_parser.dart';
import 'package:challenge/data/dataset/entity/data_export.dart';
import 'package:challenge/data/dataset/entity/dataset.dart';

/// CSVs cut from the data room for C1159, C1161, C1273, C1348 and C1394, plus every unapplied
/// payment.
String fixtureText(DataSource source) => File('test/fixture/${source.fileName}').readAsStringSync();

({Dataset dataset, DataExport export}) loadFixtures({
  DateTime? exportDate,
  Set<DataSource>? only,
}) {
  final sources = only ?? DataSource.values.toSet();
  final parsed = DatasetParser.parseAll({for (final s in sources) s: fixtureText(s)});
  final export = DataExport(
    id: 'export-1',
    exportDate: exportDate ?? DateTime(2026, 10, 31),
    uploadedBy: 'Daniel Banerjee',
    uploadedAt: DateTime(2026, 11, 2, 9),
    sources: parsed.reports,
    status: sources.length == DataSource.values.length
        ? DataExportStatus.complete
        : DataExportStatus.partial,
  );
  return (dataset: parsed.dataset, export: export);
}
