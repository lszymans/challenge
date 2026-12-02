import 'row_reader.dart';

class Invoice {
  const Invoice({
    required this.id,
    required this.customerId,
    required this.type,
    required this.issueDate,
    required this.dueDate,
    required this.servicePeriodMonths,
    required this.amount,
    required this.status,
    required this.paidDate,
    required this.paymentMethod,
  });

  factory Invoice.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return Invoice(
      id: r.str('invoice_id'),
      customerId: r.str('customer_id'),
      type: r.raw('type'),
      issueDate: r.date('issue_date'),
      dueDate: r.dateOrNull('due_date'),
      servicePeriodMonths: r.integerOrNull('service_period_months'),
      amount: r.decimal('amount'),
      status: r.raw('status'),
      paidDate: r.dateOrNull('paid_date'),
      paymentMethod: r.raw('payment_method'),
    );
  }

  final String id;
  final String customerId;

  /// subscription / implementation.
  final String type;
  final DateTime issueDate;
  final DateTime? dueDate;
  final int? servicePeriodMonths;
  final double amount;

  /// paid / open / overdue / payment_failed / written_off, as recorded in the ledger.
  final String status;
  final DateTime? paidDate;
  final String paymentMethod;

  bool get isUnpaid => status == 'open' || status == 'overdue' || status == 'payment_failed';

  /// Status says money is owed past due. Cash application lags, so this is never a fact.
  bool get isPastDuePerRecords => status == 'overdue' || status == 'payment_failed';
}
