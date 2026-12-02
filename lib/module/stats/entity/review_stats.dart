import 'dart:math' as math;

import '../../../data/stats/stats_repository.dart';

/// The picture the COO asked for: observed review time and AI cost, turned into weekly hours,
/// reviews per quarter and a monthly cost. Baselines come from docs/CS-4_context.md.
class ReviewStats {
  const ReviewStats({
    required this.reviews,
    required this.accounts,
    required this.medianMinutes,
    required this.averageMinutes,
    required this.longReviews,
    required this.aiCalls,
    required this.inputTokens,
    required this.outputTokens,
    required this.totalCostUsd,
    required this.unpricedCalls,
    required this.costPerPackUsd,
  });

  factory ReviewStats.of(List<ReviewTiming> approved, List<AiUsage> usage) {
    // A non-positive time can only come from the simulated stage date.
    final minutes = [
      for (final r in approved)
        if (r.minutes > 0) r.minutes,
    ]..sort();
    final priced = [for (final u in usage) ?u.costUsd];
    final total = priced.fold<double>(0, (sum, c) => sum + c);
    final packs = usage.map((u) => u.customerId).toSet().length;
    final middle = minutes.length ~/ 2;
    return ReviewStats(
      reviews: approved.length,
      accounts: approved.map((r) => r.customerId).toSet().length,
      medianMinutes: minutes.isEmpty
          ? null
          : (minutes.length.isOdd ? minutes[middle] : (minutes[middle - 1] + minutes[middle]) / 2),
      averageMinutes: minutes.isEmpty
          ? null
          : minutes.fold<double>(0, (sum, m) => sum + m) / minutes.length,
      longReviews: minutes.where((m) => m > longReviewMinutes).length,
      aiCalls: usage.length,
      inputTokens: usage.fold(0, (sum, u) => sum + u.inputTokens),
      outputTokens: usage.fold(0, (sum, u) => sum + u.outputTokens),
      totalCostUsd: total,
      unpricedCalls: usage.length - priced.length,
      costPerPackUsd: priced.isEmpty || packs == 0 ? null : total / packs,
    );
  }

  static const baselineReviewsPerQuarter = 60;
  static const baselineWeeklyHours = 10;
  static const targetWeeklyHours = 3;
  static const weeksPerQuarter = 13;
  static const refreshMinutesPerWeek = 10;
  static const packsPerMonth = 40;

  /// Longer than this probably includes a break, since the clock runs from open to approval.
  static const longReviewMinutes = 60;

  final int reviews;
  final int accounts;
  final double? medianMinutes;
  final double? averageMinutes;
  final int longReviews;
  final int aiCalls;
  final int inputTokens;
  final int outputTokens;
  final double totalCostUsd;
  final int unpricedCalls;

  /// Per customer helped by AI, including repeat calls.
  final double? costPerPackUsd;

  /// Weekly hours to keep today's review volume at the observed median, refresh included.
  double? get weeklyHoursAtBaseline {
    final median = medianMinutes;
    if (median == null) return null;
    return (baselineReviewsPerQuarter / weeksPerQuarter * median + refreshMinutesPerWeek) / 60;
  }

  /// Reviews per quarter that fit in the target weekly hours.
  int? get reviewsPerQuarterAtTarget {
    final median = medianMinutes;
    if (median == null) return null;
    const available = targetWeeklyHours * 60 - refreshMinutesPerWeek;
    return math.max(0, (available / median * weeksPerQuarter).floor());
  }

  /// If every pack at the planned volume used AI as much as those so far.
  double? get monthlyCostEstimateUsd {
    final perPack = costPerPackUsd;
    return perPack == null ? null : perPack * packsPerMonth;
  }
}
