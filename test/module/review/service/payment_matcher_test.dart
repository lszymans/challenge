import 'package:challenge/module/review/service/payment_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helper/fixtures.dart';

void main() {
  final dataset = loadFixtures().dataset;

  List<PaymentMatch> matchFor(String customerId) => PaymentMatcher.match(
    customer: dataset.customersById[customerId]!,
    unpaidInvoices: dataset.invoicesOf(customerId).where((i) => i.isUnpaid).toList(),
    unappliedPayments: dataset.unappliedPayments,
  );

  test('Jessop & Orwell: unapplied receipt matches the overdue invoice by name and amount', () {
    final matches = matchFor('C1273');

    expect(matches, hasLength(1));
    expect(matches.single.payment.id, isNotEmpty);
    expect(matches.single.payment.amount, 62688);
    expect(matches.single.invoice!.id, 'INV-25784');
    expect(matches.single.reason, MatchReason.nameAndAmount);
  });

  test('Delacroix, Jessop & Co does not pick up the Jessop & Orwell receipt', () {
    expect(matchFor('C1161'), isEmpty);
  });

  test('names are compared without case and with & / + as "and"', () {
    expect(
      PaymentMatcher.normaliseName('BRANDT & LOWELL CPAS'),
      PaymentMatcher.normaliseName('Brandt & Lowell CPAs'),
    );
    expect(
      PaymentMatcher.normaliseName('ACHEBE + PEMBERTON ARCHITECTS'),
      PaymentMatcher.normaliseName('Achebe & Pemberton Architects'),
    );
  });
}
