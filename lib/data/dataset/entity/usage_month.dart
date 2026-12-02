import 'row_reader.dart';

class UsageMonth {
  const UsageMonth({
    required this.month,
    required this.customerId,
    required this.seatsLicensed,
    required this.activeUsers,
    required this.logins,
    required this.invoicesSent,
    required this.paymentsCollectedUsd,
    required this.usesRetainers,
    required this.usesMilestones,
    required this.usesClientPortal,
    required this.accountingIntegration,
  });

  factory UsageMonth.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return UsageMonth(
      month: r.date('month'),
      customerId: r.str('customer_id'),
      seatsLicensed: r.integer('seats_licensed'),
      activeUsers: r.integer('active_users'),
      logins: r.integerOrNull('logins') ?? 0,
      invoicesSent: r.integerOrNull('invoices_sent') ?? 0,
      paymentsCollectedUsd: r.decimalOrNull('payments_collected_usd') ?? 0,
      usesRetainers: r.yesNo('uses_retainers'),
      usesMilestones: r.yesNo('uses_milestones'),
      usesClientPortal: r.yesNo('uses_client_portal'),
      accountingIntegration: r.raw('accounting_integration'),
    );
  }

  /// First day of the month.
  final DateTime month;
  final String customerId;
  final int seatsLicensed;

  /// Definition not documented in the data room (monthly active? distinct logins?).
  final int activeUsers;
  final int logins;

  /// Assumed: the customer's own invoices/payments run through Ledgerline ("value delivered").
  final int invoicesSent;
  final double paymentsCollectedUsd;
  final bool usesRetainers;
  final bool usesMilestones;
  final bool usesClientPortal;
  final String accountingIntegration;

  double get utilisation => seatsLicensed == 0 ? 0 : activeUsers / seatsLicensed;
}
