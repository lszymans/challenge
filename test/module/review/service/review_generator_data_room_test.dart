import 'dart:io';

import 'package:challenge/data/dataset/data_source.dart';
import 'package:challenge/data/dataset/dataset_parser.dart';
import 'package:challenge/data/dataset/entity/data_export.dart';
import 'package:challenge/data/review/entity/business_review.dart';
import 'package:challenge/data/review/entity/review_pack.dart';
import 'package:challenge/module/review/service/review_content.dart';
import 'package:challenge/module/review/service/review_generator.dart';
import 'package:flutter_test/flutter_test.dart';

const _dataRoom = 'input/ledgerline-data-room';

const _paths = {
  DataSource.customers: 'customers/customers.csv',
  DataSource.contacts: 'customers/contacts.csv',
  DataSource.contracts: 'customers/contracts.csv',
  DataSource.usage: 'product/usage_monthly.csv',
  DataSource.tickets: 'support/tickets.csv',
  DataSource.nps: 'support/nps_responses.csv',
  DataSource.invoices: 'finance/invoices.csv',
  DataSource.payments: 'finance/payments.csv',
  DataSource.arAging: 'finance/ar_aging.csv',
};

/// Runs the generator over every active customer of the full data room.
void main() {
  final available = Directory(_dataRoom).existsSync();

  test('generates a pack for every active customer', () {
    final parsed = DatasetParser.parseAll({
      for (final e in _paths.entries) e.key: File('$_dataRoom/${e.value}').readAsStringSync(),
    });
    expect(parsed.reports.values.every((r) => r.skippedRows == 0), isTrue);

    final export = DataExport(
      id: 'data-room',
      exportDate: DateTime(2026, 10, 31),
      uploadedBy: 'test',
      uploadedAt: DateTime(2026, 11, 2),
      sources: parsed.reports,
      status: DataExportStatus.complete,
    );
    final generator = ReviewGenerator(
      dataset: parsed.dataset,
      export: export,
      now: DateTime(2026, 11, 2, 10),
    );

    final active = parsed.dataset.customers.where((c) => c.isActive).toList();
    expect(active, hasLength(396));
    final counts = <String, int>{};
    for (final c in active) {
      final pack = generator.generate(c.id);
      final deck =
          '${customerDeck(
            pack: pack,
            decisions: {for (final i in pack.allItems) i.id: const ItemDecision(included: true)},
            preparedBy: 'x',
            date: DateTime(2026, 11, 2),
          )}';
      for (final item in pack.allItems.where((i) => i.audience == Audience.internalOnly)) {
        expect(deck.contains(item.text), isFalse, reason: '${c.id} ${item.id}');
      }
      for (final item in pack.allItems) {
        final key = item.id.split('.').take(2).join('.');
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    // Every unapplied receipt should be suggested to at least one customer.
    expect(counts['billing.unapplied'], greaterThanOrEqualTo(5));
    // Signal counts help tune the rules; tests have no logger.
    // ignore: avoid_print
    print((counts.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).join('\n'));
  }, skip: available ? false : 'data room not present');
}
