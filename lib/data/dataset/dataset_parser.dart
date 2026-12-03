import 'csv_table.dart';
import 'data_source.dart';
import 'entity/ar_aging_row.dart';
import 'entity/contact.dart';
import 'entity/contract_term.dart';
import 'entity/customer.dart';
import 'entity/dataset.dart';
import 'entity/invoice.dart';
import 'entity/nps_response.dart';
import 'entity/payment.dart';
import 'entity/row_reader.dart';
import 'entity/source_report.dart';
import 'entity/ticket.dart';
import 'entity/usage_month.dart';

class ParsedSource<T> {
  const ParsedSource(this.records, this.report);

  final List<T> records;
  final SourceReport report;
}

/// Turns CSV text into records. Bad rows are skipped and reported, never silently dropped.
class DatasetParser {
  const DatasetParser._();

  static ParsedSource<Object> parseSource(DataSource source, String fileName, String text) =>
      parseTable(source, fileName, CsvTable.parse(text));

  static ParsedSource<Object> parseTable(DataSource source, String fileName, CsvTable table) {
    return switch (source) {
      DataSource.customers => _parse(source, fileName, table, Customer.fromRow),
      DataSource.contacts => _parse(source, fileName, table, Contact.fromRow),
      DataSource.contracts => _parse(source, fileName, table, ContractTerm.fromRow),
      DataSource.usage => _parse(source, fileName, table, UsageMonth.fromRow),
      DataSource.tickets => _parse(source, fileName, table, Ticket.fromRow),
      DataSource.nps => _parse(source, fileName, table, NpsResponse.fromRow),
      DataSource.invoices => _parse(source, fileName, table, Invoice.fromRow),
      DataSource.payments => _parse(source, fileName, table, Payment.fromRow),
      DataSource.arAging => _parse(source, fileName, table, ArAgingRow.fromRow),
    };
  }

  /// Builds a [Dataset] from CSV text per source. Sources not present stay empty.
  static ({Dataset dataset, Map<DataSource, SourceReport> reports}) parseAll(
    Map<DataSource, String> texts,
  ) {
    final parsed = {
      for (final entry in texts.entries)
        entry.key: parseSource(entry.key, entry.key.fileName, entry.value),
    };
    List<T> records<T>(DataSource source) => parsed[source]?.records.cast<T>() ?? <T>[];

    final dataset = Dataset(
      customers: records(DataSource.customers),
      contacts: records(DataSource.contacts),
      contracts: records(DataSource.contracts),
      usage: records(DataSource.usage),
      tickets: records(DataSource.tickets),
      nps: records(DataSource.nps),
      invoices: records(DataSource.invoices),
      payments: records(DataSource.payments),
      arAging: records(DataSource.arAging),
    );
    return (
      dataset: dataset,
      reports: {for (final entry in parsed.entries) entry.key: entry.value.report},
    );
  }

  static ParsedSource<Object> _parse<T extends Object>(
    DataSource source,
    String fileName,
    CsvTable table,
    T Function(Map<String, String>) fromRow,
  ) {
    final warnings = <String>[];
    final missing = source.columns.difference(table.headers.toSet());
    if (missing.isNotEmpty) warnings.add('Missing columns: ${missing.join(', ')}');

    final records = <T>[];
    var skipped = 0;
    DateTime? latest;
    DateTime? earliest;
    for (var i = 0; i < table.rows.length; i++) {
      final row = table.rows[i];
      try {
        records.add(fromRow(row));
      } on FormatException catch (e) {
        skipped++;
        // Row numbers are 1-based and count the header line.
        warnings.add('Row ${i + 2} skipped: ${e.message}');
        continue;
      }
      for (final column in source.dateColumns) {
        final date = RowReader.parseDate(row[column] ?? '');
        if (date == null) continue;
        if (latest == null || date.isAfter(latest)) latest = date;
        if (earliest == null || date.isBefore(earliest)) earliest = date;
      }
    }

    return ParsedSource<Object>(
      records,
      SourceReport(
        source: source,
        fileName: fileName,
        rowCount: records.length,
        skippedRows: skipped,
        latestDate: latest,
        earliestDate: earliest,
        warnings: warnings,
      ),
    );
  }
}
