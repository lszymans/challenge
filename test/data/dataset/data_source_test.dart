import 'package:challenge/data/dataset/csv_table.dart';
import 'package:challenge/data/dataset/data_source.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper/fixtures.dart';

void main() {
  test('every data-room file is recognised by its columns', () {
    for (final source in DataSource.values) {
      final headers = CsvTable.parse(fixtureText(source)).headers;
      expect(DataSource.detect(headers), source, reason: source.fileName);
    }
  });

  test('AR aging is not mistaken for invoices and vice versa', () {
    final aging = CsvTable.parse(fixtureText(DataSource.arAging)).headers;
    final invoices = CsvTable.parse(fixtureText(DataSource.invoices)).headers;

    expect(DataSource.detect(aging), DataSource.arAging);
    expect(DataSource.detect(invoices), DataSource.invoices);
  });

  test('an unknown file is not detected, and the closest source explains why', () {
    final headers = ['customer_id', 'name', 'plan'];

    expect(DataSource.detect(headers), isNull);
    final closest = DataSource.closest(headers)!;
    expect(closest.source, DataSource.customers);
    expect(closest.missing, contains('renewal_date'));
  });

  test('a completely unrelated file has no closest source', () {
    expect(DataSource.closest(['foo', 'bar']), isNull);
  });
}
