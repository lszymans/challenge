import 'package:challenge/data/dataset/csv_table.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses quoted fields with commas, quotes and newlines', () {
    final table = CsvTable.parse(
      'id,body,n\r\n'
      'T1,"Hi, team ""urgent""\nsecond line",3\r\n'
      'T2,plain,4\r\n',
    );

    expect(table.headers, ['id', 'body', 'n']);
    expect(table.rows, hasLength(2));
    expect(table.rows[0]['body'], 'Hi, team "urgent"\nsecond line');
    expect(table.rows[1]['n'], '4');
  });

  test('strips a UTF-8 BOM and fills missing trailing cells', () {
    final table = CsvTable.parse('﻿a,b,c\n1,2\n');

    expect(table.headers.first, 'a');
    expect(table.rows.single, {'a': '1', 'b': '2', 'c': ''});
  });

  test('keeps values as text (no number parsing)', () {
    final table = CsvTable.parse('id,amount\nINV-1,062688.00\n');

    expect(table.rows.single['amount'], '062688.00');
  });

  test('empty input gives an empty table', () {
    final table = CsvTable.parse('');

    expect(table.headers, isEmpty);
    expect(table.rows, isEmpty);
  });
}
