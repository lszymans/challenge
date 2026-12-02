import 'package:challenge/module/data_import/entity/dataset_insights.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper/fixtures.dart';

void main() {
  test('summarises the data set', () {
    final insights = DatasetInsights.of(loadFixtures().dataset);

    expect(insights.activeCustomers, 5);
    expect(insights.unappliedPayments, 7);
    expect(insights.unappliedAmount, 87335);
    expect(insights.firstUsageMonth, DateTime(2025, 5));
    expect(insights.lastUsageMonth, DateTime(2026, 10));
    expect(insights.activeWithoutUsage, 0);
    expect(insights.totalTickets, 26);
  });
}
