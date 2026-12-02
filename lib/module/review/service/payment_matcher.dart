import '../../../data/dataset/entity/customer.dart';
import '../../../data/dataset/entity/invoice.dart';
import '../../../data/dataset/entity/payment.dart';

enum MatchReason { memoInvoiceNumber, nameAndAmount, nameOnly }

class PaymentMatch {
  const PaymentMatch({required this.payment, required this.invoice, required this.reason});

  final Payment payment;

  /// Null when only the payer name matched.
  final Invoice? invoice;
  final MatchReason reason;
}

/// Finds receipts not yet applied in the ledger that probably belong to this customer. Matches
/// are suggestions for Finance to confirm, never treated as settled.
class PaymentMatcher {
  const PaymentMatcher._();

  static List<PaymentMatch> match({
    required Customer customer,
    required List<Invoice> unpaidInvoices,
    required List<Payment> unappliedPayments,
  }) {
    final customerName = normaliseName(customer.name);
    final matches = <PaymentMatch>[];
    for (final payment in unappliedPayments) {
      final memoNumbers = RegExp(r'\d{4,}').allMatches(payment.memo).map((m) => m.group(0)!);
      final byMemo = unpaidInvoices.where(
        (i) => memoNumbers.any((n) => _digits(i.id) == n),
      );
      if (byMemo.isNotEmpty) {
        matches.add(
          PaymentMatch(
            payment: payment,
            invoice: byMemo.first,
            reason: MatchReason.memoInvoiceNumber,
          ),
        );
        continue;
      }

      // Full normalised name only: a partial match ("Jessop") would hit other customers.
      if (normaliseName(payment.payerName) != customerName) continue;
      final byAmount = unpaidInvoices.where((i) => (i.amount - payment.amount).abs() < 0.01);
      matches.add(
        PaymentMatch(
          payment: payment,
          invoice: byAmount.isEmpty ? null : byAmount.first,
          reason: byAmount.isEmpty ? MatchReason.nameOnly : MatchReason.nameAndAmount,
        ),
      );
    }
    return matches;
  }

  /// Lower case, `&`/`+` as "and", letters and digits only.
  static String normaliseName(String name) => name
      .toLowerCase()
      .replaceAll('&', ' and ')
      .replaceAll('+', ' and ')
      .replaceAll(RegExp('[^a-z0-9]'), '');

  static String _digits(String id) => id.replaceAll(RegExp(r'\D'), '');
}
