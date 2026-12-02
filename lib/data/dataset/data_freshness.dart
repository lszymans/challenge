import '../../common/service/clock.dart';
import 'data_source.dart';
import 'entity/data_export.dart';

/// How usable the latest export is today. The COO asked for stale billing/ticket data to be
/// marked, never silently reused, and for the AM to be told when the Monday export is missing.
class DataFreshness {
  const DataFreshness({
    required this.exportDate,
    required this.ageDays,
    required this.isStale,
    required this.missingThisWeek,
    required this.missingSources,
  });

  factory DataFreshness.of(DataExport export, DateTime now) {
    final today = dateOnly(now);
    final ageDays = today.difference(dateOnly(export.exportDate)).inDays;
    final monday = today.subtract(Duration(days: today.weekday - DateTime.monday));
    // Data from a weekend can be refreshed on Monday, so the refresh counts by upload time.
    final refreshedOn = dateOnly(
      export.uploadedAt.isAfter(export.exportDate) ? export.uploadedAt : export.exportDate,
    );
    return DataFreshness(
      exportDate: export.exportDate,
      ageDays: ageDays,
      isStale: ageDays > maxAgeDays,
      missingThisWeek: refreshedOn.isBefore(monday),
      missingSources: export.missingSources,
    );
  }

  static const maxAgeDays = 7;

  final DateTime exportDate;
  final int ageDays;
  final bool isStale;

  /// Nothing was uploaded since this week's Monday.
  final bool missingThisWeek;
  final Set<DataSource> missingSources;

  bool get needsWarning => isStale || missingThisWeek || missingSources.isNotEmpty;
}
