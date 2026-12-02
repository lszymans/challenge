import 'package:challenge/data/stats/stats_repository.dart';
import 'package:challenge/module/stats/entity/review_stats.dart';
import 'package:flutter_test/flutter_test.dart';

ReviewTiming _review(String customer, int minutes) => ReviewTiming(
  customerId: customer,
  customerName: customer,
  approvedBy: 'x',
  openedAt: DateTime(2026, 11, 2, 10),
  approvedAt: DateTime(2026, 11, 2, 10).add(Duration(minutes: minutes)),
);

AiUsage _call(String customer, double? cost) => AiUsage(
  customerId: customer,
  calledBy: 'x',
  model: 'm',
  inputTokens: 1000,
  outputTokens: 500,
  costUsd: cost,
  createdAt: DateTime(2026, 11, 2),
);

void main() {
  test('turns observed time into the weekly picture', () {
    final stats = ReviewStats.of([_review('A', 20), _review('B', 10), _review('B', 90)], const []);

    expect(stats.reviews, 3);
    expect(stats.accounts, 2);
    expect(stats.medianMinutes, 20);
    expect(stats.longReviews, 1);
    // 60 a quarter = 4.6 a week x 20 min, plus 10 min refresh.
    expect(stats.weeklyHoursAtBaseline, closeTo(1.71, 0.01));
    // (180 - 10) / 20 x 13 weeks.
    expect(stats.reviewsPerQuarterAtTarget, 110);
    expect(stats.monthlyCostEstimateUsd, isNull);
  });

  test('cost is per customer helped, scaled to 40 packs a month', () {
    final stats = ReviewStats.of(const [], [
      _call('A', 0.02),
      _call('A', 0.02),
      _call('B', 0.02),
      _call('C', null),
    ]);

    expect(stats.aiCalls, 4);
    expect(stats.unpricedCalls, 1);
    expect(stats.totalCostUsd, closeTo(0.06, 1e-9));
    expect(stats.costPerPackUsd, closeTo(0.02, 1e-9));
    expect(stats.monthlyCostEstimateUsd, closeTo(0.8, 1e-9));
    expect(stats.medianMinutes, isNull);
    expect(stats.weeklyHoursAtBaseline, isNull);
  });

  test('non-positive times are left out', () {
    final stats = ReviewStats.of([_review('A', -30), _review('B', 12)], const []);

    expect(stats.medianMinutes, 12);
    expect(stats.reviews, 2);
  });
}
