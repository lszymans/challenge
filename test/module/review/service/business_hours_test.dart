import 'package:challenge/module/review/service/business_hours.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('counts only time inside 8:00-18:00', () {
    // Wednesday.
    expect(businessHoursBetween(DateTime(2026, 7, 1, 7), DateTime(2026, 7, 1, 9, 30)), 1.5);
  });

  test('a ticket at night answered next morning counts from 8:00', () {
    expect(businessHoursBetween(DateTime(2026, 7, 1, 22, 27), DateTime(2026, 7, 2, 8, 45)), 0.75);
  });

  test('weekends do not count', () {
    // Friday 17:00 to Monday 9:00.
    expect(businessHoursBetween(DateTime(2026, 7, 3, 17), DateTime(2026, 7, 6, 9)), 2);
  });

  test('end before start is zero', () {
    expect(businessHoursBetween(DateTime(2026, 7, 2), DateTime(2026, 7, 1)), 0);
  });
}
