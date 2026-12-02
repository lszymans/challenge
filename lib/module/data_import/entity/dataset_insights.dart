import '../../../data/dataset/entity/dataset.dart';

/// Facts about the shared data set that affect how far its drafts can be trusted.
class DatasetInsights {
  const DatasetInsights({
    required this.activeCustomers,
    required this.pastDueInvoices,
    required this.unappliedPayments,
    required this.unappliedAmount,
    required this.unresolvedTickets,
    required this.untaggedTickets,
    required this.totalTickets,
    required this.firstTicketDate,
    required this.firstUsageMonth,
    required this.lastUsageMonth,
    required this.activeWithoutUsage,
  });

  factory DatasetInsights.of(Dataset dataset) {
    final active = dataset.customers.where((c) => c.isActive).toList();
    final unapplied = dataset.unappliedPayments;
    DateTime? min(Iterable<DateTime> dates) =>
        dates.isEmpty ? null : dates.reduce((a, b) => b.isBefore(a) ? b : a);
    DateTime? max(Iterable<DateTime> dates) =>
        dates.isEmpty ? null : dates.reduce((a, b) => b.isAfter(a) ? b : a);
    final lastUsageMonth = max(dataset.usage.map((u) => u.month));
    final withLatestUsage = {
      for (final u in dataset.usage)
        if (u.month == lastUsageMonth) u.customerId,
    };
    return DatasetInsights(
      activeCustomers: active.length,
      pastDueInvoices: dataset.invoices.where((i) => i.isPastDuePerRecords).length,
      unappliedPayments: unapplied.length,
      unappliedAmount: unapplied.fold(0, (sum, p) => sum + p.amount),
      unresolvedTickets: dataset.tickets.where((t) => t.isUnresolved).length,
      untaggedTickets: dataset.tickets.where((t) => t.category.isEmpty).length,
      totalTickets: dataset.tickets.length,
      firstTicketDate: min(dataset.tickets.map((t) => t.createdAt)),
      firstUsageMonth: min(dataset.usage.map((u) => u.month)),
      lastUsageMonth: lastUsageMonth,
      activeWithoutUsage: active.where((c) => !withLatestUsage.contains(c.id)).length,
    );
  }

  final int activeCustomers;
  final int pastDueInvoices;
  final int unappliedPayments;
  final double unappliedAmount;
  final int unresolvedTickets;
  final int untaggedTickets;
  final int totalTickets;
  final DateTime? firstTicketDate;
  final DateTime? firstUsageMonth;
  final DateTime? lastUsageMonth;

  /// Active customers with no row in the newest usage month.
  final int activeWithoutUsage;
}
