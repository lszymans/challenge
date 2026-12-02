import 'package:challenge/data/dataset/data_freshness.dart';
import 'package:challenge/data/dataset/data_source.dart';
import 'package:challenge/data/dataset/entity/data_export.dart';
import 'package:flutter_test/flutter_test.dart';

DataExport _export({required DateTime exportDate, required DateTime uploadedAt}) => DataExport(
  id: 'e',
  exportDate: exportDate,
  uploadedBy: 'x',
  uploadedAt: uploadedAt,
  sources: const {},
  status: DataExportStatus.partial,
);

void main() {
  test('Saturday data uploaded on Monday is fresh and counts as this week', () {
    final f = DataFreshness.of(
      _export(exportDate: DateTime(2026, 10, 31), uploadedAt: DateTime(2026, 11, 2, 9)),
      DateTime(2026, 11, 4, 12),
    );

    expect(f.ageDays, 4);
    expect(f.isStale, isFalse);
    expect(f.missingThisWeek, isFalse);
  });

  test("more than 7 days old is stale, and last week's upload is missing this week", () {
    final f = DataFreshness.of(
      _export(exportDate: DateTime(2026, 10, 31), uploadedAt: DateTime(2026, 11, 2, 9)),
      DateTime(2026, 11, 9, 10),
    );

    expect(f.ageDays, 9);
    expect(f.isStale, isTrue);
    expect(f.missingThisWeek, isTrue);
    expect(f.needsWarning, isTrue);
  });

  test('sources not in the export are reported as missing', () {
    final f = DataFreshness.of(
      _export(exportDate: DateTime(2026, 11, 2), uploadedAt: DateTime(2026, 11, 2)),
      DateTime(2026, 11, 2),
    );

    expect(f.missingSources, DataSource.values.toSet());
  });
}
