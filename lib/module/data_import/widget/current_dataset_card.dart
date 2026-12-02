import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../common/service/clock.dart';
import '../../../common/util/formatters.dart';
import '../../../data/dataset/data_source.dart';
import '../../../data/dataset/entity/data_export.dart';
import '../../../data/dataset/export_repository.dart';
import '../entity/dataset_insights.dart';

/// What is in the shared data set right now, per file, and what to watch out for.
class CurrentDatasetCard extends StatelessWidget {
  const CurrentDatasetCard({super.key, required this.loaded});

  final LoadedExport loaded;

  @override
  Widget build(BuildContext context) {
    final export = loaded.export;
    final textTheme = Theme.of(context).textTheme;
    final uploaded = DateFormat.yMMMd(context.locale.toString()).add_Hm().format(export.uploadedAt);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.spaceM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr(LocaleKeys.datasetTitle), style: textTheme.titleLarge),
            const SizedBox(height: AppDimens.spaceXS),
            Text(
              context.tr(
                LocaleKeys.datasetUploaded,
                namedArgs: {
                  'date': context.formatDate(export.exportDate),
                  'name': export.uploadedBy,
                  'uploaded': uploaded,
                },
              ),
            ),
            Text(
              context.tr(
                export.status == DataExportStatus.complete
                    ? LocaleKeys.datasetComplete
                    : LocaleKeys.datasetPartial,
                namedArgs: {
                  'count': '${export.sources.length}',
                  'total': '${DataSource.values.length}',
                },
              ),
            ),
            const SizedBox(height: AppDimens.spaceS),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(context.tr(LocaleKeys.importColumnSource))),
                  DataColumn(label: Text(context.tr(LocaleKeys.importColumnFile))),
                  DataColumn(label: Text(context.tr(LocaleKeys.datasetColumnUploaded))),
                  DataColumn(label: Text(context.tr(LocaleKeys.importColumnRows)), numeric: true),
                  DataColumn(label: Text(context.tr(LocaleKeys.datasetColumnLastRecord))),
                  DataColumn(label: Text(context.tr(LocaleKeys.datasetColumnState))),
                ],
                rows: [for (final source in DataSource.values) _row(context, source, uploaded)],
              ),
            ),
            const SizedBox(height: AppDimens.spaceM),
            Text(context.tr(LocaleKeys.datasetInsightsTitle), style: textTheme.titleSmall),
            const SizedBox(height: AppDimens.spaceXS),
            for (final line in _insights(context)) Text('• $line'),
          ],
        ),
      ),
    );
  }

  DataRow _row(BuildContext context, DataSource source, String uploaded) {
    final report = loaded.export.sources[source];
    final latest = report?.latestDate;
    // Compared by day: times later on the export day itself are expected.
    final isAfterExportDay =
        latest != null && dateOnly(latest).isAfter(dateOnly(loaded.export.exportDate));

    final state = report == null
        ? [context.tr(LocaleKeys.datasetStateMissing)]
        : [
            if (report.skippedRows > 0)
              context.tr(
                LocaleKeys.importSkippedRows,
                namedArgs: {'count': '${report.skippedRows}'},
              ),
            ...report.warnings.where((w) => !w.startsWith('Row ')),
            if (isAfterExportDay) context.tr(LocaleKeys.datasetStateAfterExport),
          ];
    final ok = report != null && state.isEmpty;

    return DataRow(
      cells: [
        DataCell(Text(source.fileName)),
        DataCell(Text(report?.fileName ?? '-')),
        DataCell(Text(report == null ? '-' : uploaded)),
        DataCell(Text(report == null ? '-' : '${report.rowCount}')),
        DataCell(
          Text(
            latest != null
                ? context.formatDate(latest)
                : report != null && source.dateColumns.isEmpty
                ? context.tr(LocaleKeys.datasetNoDates)
                : '-',
          ),
        ),
        DataCell(
          Text(
            ok ? context.tr(LocaleKeys.datasetStateOk) : state.join('\n'),
            style: TextStyle(color: ok ? null : AppColors.secondary),
          ),
        ),
      ],
    );
  }

  /// Only for files that are present: a missing file must not read as "zero".
  List<String> _insights(BuildContext context) {
    final insights = DatasetInsights.of(loaded.dataset);
    final has = loaded.export.sources.containsKey;
    final month = DateFormat.yMMM(context.locale.toString());
    final firstTicket = insights.firstTicketDate;
    final firstMonth = insights.firstUsageMonth;
    final lastMonth = insights.lastUsageMonth;
    return [
      if (has(DataSource.customers))
        context.tr(
          LocaleKeys.datasetActiveCustomers,
          namedArgs: {'count': '${insights.activeCustomers}'},
        ),
      if (has(DataSource.usage) && firstMonth != null && lastMonth != null)
        context.tr(
          LocaleKeys.datasetUsageRange,
          namedArgs: {'from': month.format(firstMonth), 'to': month.format(lastMonth)},
        ),
      if (has(DataSource.usage) && has(DataSource.customers) && insights.activeWithoutUsage > 0)
        context.tr(
          LocaleKeys.datasetWithoutUsage,
          namedArgs: {'count': '${insights.activeWithoutUsage}'},
        ),
      if (has(DataSource.tickets) && firstTicket != null) ...[
        context.tr(
          LocaleKeys.datasetTickets,
          namedArgs: {
            'count': '${insights.totalTickets}',
            'from': context.formatDate(firstTicket),
          },
        ),
        context.tr(
          LocaleKeys.datasetTicketState,
          namedArgs: {
            'open': '${insights.unresolvedTickets}',
            'untagged': '${insights.untaggedTickets}',
          },
        ),
      ],
      if (has(DataSource.invoices))
        context.tr(
          LocaleKeys.datasetPastDue,
          namedArgs: {'count': '${insights.pastDueInvoices}'},
        ),
      if (has(DataSource.payments))
        context.tr(
          LocaleKeys.datasetUnapplied,
          namedArgs: {
            'count': '${insights.unappliedPayments}',
            'amount': context.formatUsd(insights.unappliedAmount),
          },
        ),
    ];
  }
}
