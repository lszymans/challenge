import 'row_reader.dart';

class ArAgingRow {
  const ArAgingRow({
    required this.invoiceId,
    required this.customerId,
    required this.amount,
    required this.daysPastDue,
    required this.bucket,
    required this.status,
  });

  factory ArAgingRow.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return ArAgingRow(
      invoiceId: r.str('invoice_id'),
      customerId: r.str('customer_id'),
      amount: r.decimal('amount'),
      daysPastDue: r.integerOrNull('days_past_due') ?? 0,
      bucket: r.raw('bucket'),
      status: r.raw('status'),
    );
  }

  final String invoiceId;
  final String customerId;
  final double amount;
  final int daysPastDue;
  final String bucket;
  final String status;
}
