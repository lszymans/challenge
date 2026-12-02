import 'row_reader.dart';

class Payment {
  const Payment({
    required this.id,
    required this.receivedDate,
    required this.amount,
    required this.method,
    required this.payerName,
    required this.memo,
    required this.appliedDate,
    required this.invoiceId,
  });

  factory Payment.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return Payment(
      id: r.str('payment_id'),
      receivedDate: r.date('received_date'),
      amount: r.decimal('amount'),
      method: r.raw('method'),
      payerName: r.raw('payer_name'),
      memo: r.raw('memo'),
      appliedDate: r.dateOrNull('applied_date'),
      invoiceId: r.strOrNull('invoice_id'),
    );
  }

  final String id;
  final DateTime receivedDate;
  final double amount;
  final String method;
  final String payerName;
  final String memo;
  final DateTime? appliedDate;

  /// Null for receipts not yet matched to an invoice (cash application lags 3-5 working days).
  final String? invoiceId;

  bool get isUnapplied => invoiceId == null;
}
