import 'package:material_ui/material_ui.dart';

import '../../../data/dataset/data_freshness.dart';
import '../../../data/dataset/entity/data_export.dart';
import '../../resource/resources.dart';
import '../../util/formatters.dart';

/// Shows how fresh the shared export is, and warns when it is stale or incomplete.
class DataStatusBanner extends StatelessWidget {
  const DataStatusBanner({
    super.key,
    required this.isLoading,
    required this.export,
    required this.freshness,
    required this.error,
    required this.onRetry,
  });

  final bool isLoading;
  final DataExport? export;
  final DataFreshness? freshness;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const LinearProgressIndicator();

    final error = this.error;
    if (error != null) {
      return _Banner(
        color: AppColors.error2,
        icon: Icons.error_outline,
        lines: [
          context.tr(LocaleKeys.dataStatusLoadError, namedArgs: {'error': error}),
        ],
        action: TextButton(onPressed: onRetry, child: Text(context.tr(LocaleKeys.retry))),
      );
    }

    final export = this.export;
    final freshness = this.freshness;
    if (export == null || freshness == null) {
      return _Banner(
        color: AppColors.info2,
        icon: Icons.info_outline,
        lines: [context.tr(LocaleKeys.dataStatusNoData)],
      );
    }

    final lines = [
      context.tr(
        LocaleKeys.dataStatusAsOf,
        namedArgs: {
          'date': context.formatDate(export.exportDate),
          'name': export.uploadedBy,
          'uploaded': context.formatDate(export.uploadedAt),
        },
      ),
      if (freshness.isStale)
        context.tr(LocaleKeys.dataStatusStale, namedArgs: {'days': '${freshness.ageDays}'}),
      if (freshness.missingThisWeek) context.tr(LocaleKeys.dataStatusMissingThisWeek),
      if (freshness.missingSources.isNotEmpty)
        context.tr(
          LocaleKeys.dataStatusMissingSources,
          namedArgs: {'sources': freshness.missingSources.map((s) => s.fileName).join(', ')},
        ),
    ];

    return _Banner(
      color: freshness.needsWarning ? AppColors.secondary : AppColors.success2,
      icon: freshness.needsWarning ? Icons.warning_amber : Icons.check_circle_outline,
      lines: lines,
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.color, required this.icon, required this.lines, this.action});

  final Color color;
  final IconData icon;
  final List<String> lines;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.spaceM,
          vertical: AppDimens.spaceS,
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.black),
            const SizedBox(width: AppDimens.spaceS),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in lines)
                    Text(line, style: const TextStyle(color: AppColors.black)),
                ],
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
