import '../../../data/dataset/entity/customer.dart';
import '../../../data/review/entity/business_review.dart';

/// Which customers the list shows, by how far their review has got.
enum ReviewFilter {
  noReview,
  drafts,
  approved,
  all;

  bool matches(CustomerReviews? reviews) => switch (this) {
    noReview => reviews == null,
    drafts => reviews?.latest.status == ReviewStatus.draft,
    approved => reviews?.approved != null,
    all => true,
  };
}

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
