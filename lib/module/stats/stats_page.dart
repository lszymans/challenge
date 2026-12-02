import 'package:material_ui/material_ui.dart';

import '../../common/resource/resources.dart';
import '../../common/util/formatters.dart';
import '../../common/vm/base/base.dart';
import 'entity/review_stats.dart';
import 'vm/stats_vm.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<StatsVm>();

    return SignalBuilder(
      builder: (context) {
        final error = vm.error.value;
        final data = vm.data.value;
        if (error != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.tr(LocaleKeys.dataStatusLoadError, namedArgs: {'error': error})),
                TextButton(onPressed: vm.load, child: Text(context.tr(LocaleKeys.retry))),
              ],
            ),
          );
        }
        if (data == null) return const Center(child: CircularProgressIndicator());
        return _Stats(data: data);
      },
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.data});

  final StatsData data;

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;
    final textTheme = Theme.of(context).textTheme;
    String minutes(double? value) => value == null ? '-' : value.toStringAsFixed(1);
    String usd(double? value) => value == null ? '-' : '\$${value.toStringAsFixed(4)}';

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: AppDimens.spaceL, bottom: AppDimens.spaceS),
      child: Text(text, style: textTheme.titleLarge),
    );
    Widget tiles(List<(String, String)> values) => Wrap(
      spacing: AppDimens.spaceM,
      runSpacing: AppDimens.spaceM,
      children: [
        for (final (label, value) in values)
          Container(
            width: 220,
            padding: const EdgeInsets.all(AppDimens.spaceM),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppDimens.textFieldRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: textTheme.headlineSmall),
                Text(label, style: textTheme.bodySmall),
              ],
            ),
          ),
      ],
    );
    Widget table(List<String> columns, List<List<String>> rows) => rows.isEmpty
        ? Text(context.tr(LocaleKeys.statsEmpty))
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [for (final c in columns) DataColumn(label: Text(c))],
              rows: [
                for (final row in rows)
                  DataRow(cells: [for (final cell in row) DataCell(Text(cell))]),
              ],
            ),
          );

    return ListView(
      padding: const EdgeInsets.all(AppDimens.spaceL),
      children: [
        Text(context.tr(LocaleKeys.statsTitle), style: textTheme.headlineSmall),
        heading(context.tr(LocaleKeys.statsWeekly)),
        tiles([
          (
            context.tr(
              LocaleKeys.statsWeeklyHours,
              namedArgs: {
                'today': '${ReviewStats.baselineWeeklyHours}',
                'target': '${ReviewStats.targetWeeklyHours}',
              },
            ),
            stats.weeklyHoursAtBaseline?.toStringAsFixed(1) ?? '-',
          ),
          (
            context.tr(
              LocaleKeys.statsCapacity,
              namedArgs: {
                'hours': '${ReviewStats.targetWeeklyHours}',
                'today': '${ReviewStats.baselineReviewsPerQuarter}',
              },
            ),
            '${stats.reviewsPerQuarterAtTarget ?? '-'}',
          ),
          (
            context.tr(
              LocaleKeys.statsMonthlyCost,
              namedArgs: {'count': '${ReviewStats.packsPerMonth}'},
            ),
            usd(stats.monthlyCostEstimateUsd),
          ),
        ]),
        const SizedBox(height: AppDimens.spaceS),
        Text(context.tr(LocaleKeys.statsCaveat), style: textTheme.bodySmall),
        heading(context.tr(LocaleKeys.statsReviewTime)),
        tiles([
          (context.tr(LocaleKeys.statsApproved), '${stats.reviews}'),
          (context.tr(LocaleKeys.statsAccounts), '${stats.accounts}'),
          (context.tr(LocaleKeys.statsMedian), minutes(stats.medianMinutes)),
          (context.tr(LocaleKeys.statsAverage), minutes(stats.averageMinutes)),
          (
            context.tr(
              LocaleKeys.statsLong,
              namedArgs: {'minutes': '${ReviewStats.longReviewMinutes}'},
            ),
            '${stats.longReviews}',
          ),
        ]),
        const SizedBox(height: AppDimens.spaceM),
        table(
          [
            context.tr(LocaleKeys.statsCustomer),
            context.tr(LocaleKeys.statsBy),
            context.tr(LocaleKeys.statsDate),
            context.tr(LocaleKeys.statsMinutes),
          ],
          [
            for (final r in data.reviews)
              [
                r.customerName,
                r.approvedBy,
                context.formatDate(r.approvedAt),
                minutes(r.minutes),
              ],
          ],
        ),
        heading(context.tr(LocaleKeys.statsAi)),
        tiles([
          (context.tr(LocaleKeys.statsCalls), '${stats.aiCalls}'),
          (context.tr(LocaleKeys.statsTokens), '${stats.inputTokens} / ${stats.outputTokens}'),
          (context.tr(LocaleKeys.statsTotalCost), usd(stats.totalCostUsd)),
          (context.tr(LocaleKeys.statsPerPack), usd(stats.costPerPackUsd)),
        ]),
        if (stats.unpricedCalls > 0)
          Text(
            context.tr(
              LocaleKeys.statsUnpriced,
              namedArgs: {'count': '${stats.unpricedCalls}'},
            ),
            style: const TextStyle(color: AppColors.secondary),
          ),
        const SizedBox(height: AppDimens.spaceM),
        table(
          [
            context.tr(LocaleKeys.statsCustomer),
            context.tr(LocaleKeys.statsBy),
            context.tr(LocaleKeys.statsDate),
            context.tr(LocaleKeys.statsModel),
            context.tr(LocaleKeys.statsTokens),
            context.tr(LocaleKeys.statsCost),
          ],
          [
            for (final u in data.usage)
              [
                u.customerId,
                u.calledBy,
                context.formatDate(u.createdAt),
                u.model,
                '${u.inputTokens} / ${u.outputTokens}',
                usd(u.costUsd),
              ],
          ],
        ),
      ],
    );
  }
}
