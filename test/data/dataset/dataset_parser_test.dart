import 'package:challenge/data/dataset/data_source.dart';
import 'package:challenge/data/dataset/dataset_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper/fixtures.dart';

void main() {
  test('parses all fixtures into records indexed by customer', () {
    final dataset = loadFixtures().dataset;

    expect(dataset.customers, hasLength(5));
    expect(dataset.customersById['C1273']!.name, 'Jessop & Orwell Agency');
    expect(dataset.usageOf('C1159'), hasLength(18));
    expect(dataset.usageOf('C1159').first.month, DateTime(2025, 5));
    expect(dataset.ticketsOf('C1348').map((t) => t.id), contains('T880410'));
    expect(dataset.npsOf('C1348'), isEmpty);
    expect(dataset.unappliedPayments, hasLength(7));
  });

  test('reports row count and latest date per source', () {
    final reports = loadFixtures().export.sources;

    expect(reports[DataSource.customers]!.rowCount, 5);
    expect(reports[DataSource.usage]!.latestDate, DateTime(2026, 10));
    expect(reports[DataSource.usage]!.earliestDate, DateTime(2025, 5));
    expect(reports[DataSource.payments]!.latestDate, DateTime(2026, 10, 31));
    expect(reports.values.every((r) => r.skippedRows == 0), isTrue);
  });

  test('skips and reports rows with missing required values', () {
    const text =
        'invoice_id,customer_id,type,issue_date,due_date,amount,status,paid_date,payment_method\n'
        'INV-1,C1,subscription,2026-01-01,2026-01-31,100.00,paid,2026-01-20,ach\n'
        'INV-2,C1,subscription,not-a-date,2026-01-31,100.00,paid,,ach\n'
        'INV-3,,subscription,2026-01-01,2026-01-31,100.00,open,,ach\n';

    final parsed = DatasetParser.parseSource(DataSource.invoices, 'invoices.csv', text);

    expect(parsed.records, hasLength(1));
    expect(parsed.report.skippedRows, 2);
    expect(parsed.report.warnings, [
      'Row 3 skipped: issue_date is not a date: "not-a-date"',
      'Row 4 skipped: missing customer_id',
    ]);
  });

  test('warns about missing columns', () {
    const text = 'response_id,survey,responded_on,customer_id,score\nN1,2025-03,2025-03-25,C1,9\n';

    final parsed = DatasetParser.parseSource(DataSource.nps, 'nps.csv', text);

    expect(parsed.report.warnings.first, 'Missing columns: respondent_email');
    expect(parsed.records, hasLength(1));
  });
}
