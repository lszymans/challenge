import '../../../data/dataset/entity/customer.dart';
import '../../../data/review/entity/business_review.dart';

class CustomerRow {
  const CustomerRow({
    required this.customer,
    required this.daysToRenewal,
    required this.pastDueInvoices,
    required this.latestReview,
  });

  final Customer customer;
  final int? daysToRenewal;

  /// Invoices marked overdue or payment failed in the ledger (unconfirmed, see billing caveat).
  final int pastDueInvoices;
  final BusinessReview? latestReview;
}
