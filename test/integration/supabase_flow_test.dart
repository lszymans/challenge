import 'dart:io';

import 'package:challenge/data/dataset/data_source.dart';
import 'package:challenge/data/dataset/dataset_parser.dart';
import 'package:challenge/data/dataset/export_repository.dart';
import 'package:challenge/data/remote/supabase_data_source.dart';
import 'package:challenge/data/review/entity/business_review.dart';
import 'package:challenge/data/review/review_repository.dart';
import 'package:challenge/module/review/service/deck_builder.dart';
import 'package:challenge/module/review/service/review_generator.dart';
import 'package:challenge/module/review/service/review_pdf_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Runs the import -> draft -> approve flow against a running local Supabase
/// (`supabase start`) as a seeded staff user. Skipped unless SUPABASE_IT_URL, SUPABASE_IT_KEY,
/// SUPABASE_IT_EMAIL and SUPABASE_IT_PASSWORD are set.
void main() {
  final url = Platform.environment['SUPABASE_IT_URL'];
  final key = Platform.environment['SUPABASE_IT_KEY'];
  final email = Platform.environment['SUPABASE_IT_EMAIL'];
  final password = Platform.environment['SUPABASE_IT_PASSWORD'];
  const dataRoom = 'input/ledgerline-data-room';
  const paths = {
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

  test('import, draft, approve and download against local Supabase', () async {
    final client = SupabaseClient(
      url!,
      key!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await client.auth.signInWithPassword(email: email, password: password!);
    final remote = SupabaseDataSource(client);
    final exports = ExportRepository(remote);
    final reviews = ReviewRepository(remote);

    final files = [
      for (final e in paths.entries)
        () {
          final text = File('$dataRoom/${e.value}').readAsStringSync();
          return ExportFile(
            source: e.key,
            text: text,
            report: DatasetParser.parseSource(e.key, e.key.fileName, text).report,
          );
        }(),
    ];
    final export = await exports.upload(
      files: files,
      exportDate: DateTime(2026, 10, 31),
      uploadedBy: 'Integration test',
    );
    expect(export.status.name, 'complete');

    final loaded = (await exports.loadLatest(refresh: true))!;
    expect(loaded.export.id, export.id);
    expect(loaded.dataset.customers, hasLength(508));

    final generator = ReviewGenerator(
      dataset: loaded.dataset,
      export: loaded.export,
      now: DateTime(2026, 11, 2, 10),
    );
    final drafts = <BusinessReview>[];
    for (final id in ['C1159', 'C1273', 'C1348']) {
      drafts.add(
        await reviews.createDraft(
          pack: generator.generate(id),
          accountManager: loaded.dataset.customersById[id]!.accountManager,
          openedAt: DateTime(2026, 11, 2, 10),
        ),
      );
    }

    final draft = drafts.first;
    final decisions = {
      for (final item in draft.pack.allItems)
        item.id: ItemDecision.initial(item).copyWith(acknowledged: true),
    };
    final saved = await reviews.saveDraft(id: draft.id, decisions: decisions, amNotes: 'Checked');
    expect(saved.amNotes, 'Checked');

    final brief = await ReviewPdfBuilder().build(
      pack: draft.pack,
      decisions: decisions,
      amNotes: 'Checked',
      accountManager: draft.accountManager,
      approvedAt: DateTime(2026, 11, 2, 10, 20),
    );
    final deck = await DeckBuilder(remote).build(
      pack: draft.pack,
      decisions: decisions,
      accountManager: draft.accountManager,
      approvedAt: DateTime(2026, 11, 2, 10, 20),
    );
    expect(String.fromCharCodes(deck.take(2)), 'PK');
    final approved = await reviews.approve(
      review: saved,
      decisions: decisions,
      amNotes: 'Checked',
      briefBytes: brief,
      deckBytes: deck,
      approvedBy: draft.accountManager,
      approvedAt: DateTime(2026, 11, 2, 10, 20),
    );
    expect(approved.status, ReviewStatus.approved);
    expect(approved.reviewDuration, const Duration(minutes: 20));

    expect(await reviews.downloadFile(approved.briefPath!), brief);
    expect(await reviews.downloadFile(approved.deckPath!), deck);

    final latest = await reviews.byCustomer();
    expect(latest['C1159']!.latest.status, ReviewStatus.approved);
  }, skip: [url, key, email, password].contains(null) ? 'set the SUPABASE_IT_* variables' : false);
}
