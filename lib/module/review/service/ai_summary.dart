import '../../../data/dataset/entity/data_export.dart';
import '../../../data/dataset/entity/dataset.dart';
import '../../../data/dataset/entity/plan.dart';
import '../../../data/dataset/entity/ticket.dart';
import 'business_hours.dart';
import 'payment_matcher.dart';
import 'ticket_signals.dart';

const _categories = {'How-to', 'Billing', 'Bug', 'Account change'};
const _priorities = {'low', 'normal', 'high', 'urgent'};

/// Everything that is sent to Claude, and nothing else: categories, counts, dates, usage figures
/// and the customer ID. No names, ticket text, contact details or amounts of money, because
/// there is no data processing agreement. The `review-assist` function rejects anything else.
Map<String, dynamic> anonymisedSummary({
  required Dataset dataset,
  required DataExport export,
  required String customerId,
}) {
  final customer = dataset.customersById[customerId]!;
  final usage = dataset.usageOf(customerId);
  final latest = usage.isEmpty ? null : usage.last;
  final tickets = dataset.ticketsOf(customerId);
  final unpaid = dataset.invoicesOf(customerId).where((i) => i.isUnpaid).toList();
  final pastDue = unpaid.where(
    (i) => i.isPastDuePerRecords || (i.dueDate != null && i.dueDate!.isBefore(export.exportDate)),
  );
  final ages = [
    for (final i in pastDue)
      if (i.dueDate != null) export.exportDate.difference(i.dueDate!).inDays,
  ]..sort();

  final grouped = <(String, String, String), int>{};
  for (final t in tickets) {
    final key = (
      _month(t.createdAt),
      t.category.isEmpty
          ? 'Uncategorised'
          : (_categories.contains(t.category) ? t.category : 'Other'),
      _priorities.contains(t.priority) ? t.priority : 'other',
    );
    grouped[key] = (grouped[key] ?? 0) + 1;
  }

  // Ticket text is read here, in the app; only the matched category names leave.
  String text(Ticket t) => '${t.subject}\n${t.body}';
  final hours = [
    for (final t in tickets)
      if (t.firstResponseAt != null) businessHoursBetween(t.createdAt, t.firstResponseAt!),
  ]..sort();

  return {
    'customerId': customer.id,
    'plan': customer.plan?.label ?? 'Unknown',
    'asOf': _day(export.exportDate),
    'renewalDate': customer.renewalDate == null ? null : _day(customer.renewalDate!),
    'seatsLicensed': customer.currentSeats,
    'usage': [
      for (final u in usage.length <= 12 ? usage : usage.sublist(usage.length - 12))
        {
          'month': _month(u.month),
          'seatsLicensed': u.seatsLicensed,
          'activeUsers': u.activeUsers,
          'logins': u.logins,
          'invoicesSent': u.invoicesSent,
        },
    ],
    'features': {
      'retainers': latest?.usesRetainers ?? false,
      'milestones': latest?.usesMilestones ?? false,
      'clientPortal': latest?.usesClientPortal ?? false,
      'accountingIntegration': latest != null && latest.accountingIntegration != 'none',
    },
    'tickets': {
      'total': tickets.length,
      'unresolved': tickets.where((t) => t.isUnresolved).length,
      'byMonth': [
        for (final e in grouped.entries)
          {'month': e.key.$1, 'category': e.key.$2, 'priority': e.key.$3, 'count': e.value},
      ],
      'signals': [
        for (final t in tickets)
          for (final s in sensitiveSignalsIn(text(t)))
            {'signal': s.name, 'date': _day(t.createdAt)},
      ],
      'featureRequests': [
        for (final t in tickets)
          for (final s in expansionSignalsIn(text(t)))
            {'feature': s.name, 'date': _day(t.createdAt)},
      ],
      'medianFirstResponseHours': hours.isEmpty
          ? null
          : double.parse(hours[hours.length ~/ 2].toStringAsFixed(1)),
      'missedResponseCommitment': customer.plan == Plan.enterprise
          ? hours.where((h) => h > 1).length
          : 0,
      'csatRatings': [for (final t in tickets) ?t.csatRating],
    },
    'billing': {
      'pastDueInvoices': pastDue.length,
      'oldestPastDueDays': ages.isEmpty || ages.last < 0 ? null : ages.last,
      'possibleUnappliedPayments': PaymentMatcher.match(
        customer: customer,
        unpaidInvoices: unpaid,
        unappliedPayments: dataset.unappliedPayments,
      ).length,
    },
    'nps': [
      for (final r in dataset.npsOf(customerId)) {'date': _day(r.respondedOn), 'score': r.score},
    ],
  };
}

String _day(DateTime d) => d.toIso8601String().substring(0, 10);

String _month(DateTime d) => d.toIso8601String().substring(0, 7);
