import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../common/util/formatters.dart';
import '../entity/import_candidate.dart';

class ImportCandidatesTable extends StatelessWidget {
  const ImportCandidatesTable({super.key, required this.candidates});

  final List<ImportCandidate> candidates;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          DataColumn(label: Text(context.tr(LocaleKeys.importColumnFile))),
          DataColumn(label: Text(context.tr(LocaleKeys.importColumnSource))),
          DataColumn(label: Text(context.tr(LocaleKeys.importColumnRows)), numeric: true),
          DataColumn(label: Text(context.tr(LocaleKeys.importColumnLatest))),
          DataColumn(label: Text(context.tr(LocaleKeys.importColumnWarnings))),
        ],
        rows: [for (final c in candidates) _row(context, c)],
      ),
    );
  }

  DataRow _row(BuildContext context, ImportCandidate c) {
    final report = c.report;
    final latest = report?.latestDate;
    return DataRow(
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                c.isUsable ? Icons.check_circle : Icons.cancel,
                size: 18,
                color: c.isUsable ? AppColors.success : AppColors.error,
              ),
              const SizedBox(width: AppDimens.spaceS),
              Text(c.fileName),
            ],
          ),
        ),
        DataCell(Text(c.source?.fileName ?? '-')),
        DataCell(Text(report == null ? '-' : '${report.rowCount}')),
        DataCell(Text(latest == null ? '-' : context.formatDate(latest))),
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Text(_warnings(context, c), maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
    );
  }

  String _warnings(BuildContext context, ImportCandidate c) {
    final readError = c.readError;
    if (readError != null) {
      return context.tr(LocaleKeys.importReadError, namedArgs: {'error': readError});
    }
    if (!c.isUsable) {
      final closest = c.closestMatch;
      if (closest == null) return context.tr(LocaleKeys.importNotCsv);
      return context.tr(
        LocaleKeys.importNotRecognised,
        namedArgs: {'source': closest.source.fileName, 'columns': closest.missing.join(', ')},
      );
    }
    final report = c.report!;
    return [
      if (c.replacedEarlier) context.tr(LocaleKeys.importReplaced),
      if (report.skippedRows > 0)
        context.tr(LocaleKeys.importSkippedRows, namedArgs: {'count': '${report.skippedRows}'}),
      ...report.warnings.where((w) => !w.startsWith('Row ')),
      ...report.warnings.where((w) => w.startsWith('Row ')).take(2),
    ].join('\n');
  }
}
