import 'package:challenge/data/dataset/data_source.dart';
import 'package:challenge/data/review/entity/business_review.dart';
import 'package:challenge/data/review/entity/review_pack.dart';
import 'package:challenge/module/review/service/review_content.dart';
import 'package:challenge/module/review/service/review_generator.dart';
import 'package:challenge/module/review/service/review_pdf_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helper/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fixtures = loadFixtures();
  final pack = ReviewGenerator(
    dataset: fixtures.dataset,
    export: fixtures.export,
    now: DateTime(2026, 11, 2, 10),
  ).generate('C1273');

  Map<String, dynamic> deck(Map<String, ItemDecision> decisions) => customerDeck(
    pack: pack,
    decisions: decisions,
    preparedBy: 'Nadia Sinclair',
    date: DateTime(2026, 11, 2),
  );

  List<String> titles(Map<String, dynamic> deck) => [
    for (final slide in deck['slides'] as List<Map<String, dynamic>>) slide['title'] as String,
  ];

  test('switching every item on still keeps internal ones out of the deck', () {
    final everything = {
      for (final item in pack.allItems)
        item.id: const ItemDecision(included: true, acknowledged: true),
    };
    final text = '${deck(everything)}';

    for (final item in pack.allItems.where((i) => i.audience == Audience.internalOnly)) {
      expect(text, isNot(contains(item.text)), reason: item.id);
    }
    expect(text, isNot(contains('Overdue')));
    expect(text, isNot(contains(pack.watchOut)));
  });

  test('the deck has the customer slides in order, with charts', () {
    final result = deck(const {});

    expect(titles(result), [
      'Your account',
      'Value delivered',
      'Adoption',
      'Support summary',
      'Proposed agenda',
    ]);
    final value = (result['slides'] as List<Map<String, dynamic>>)[1];
    expect((value['chart'] as Map<String, dynamic>)['values'], hasLength(12));
  });

  test('sections and items can be switched off, and edits are used', () {
    final result = deck({
      sectionDecisionKey(ReviewOutput.deck, ReviewSectionKind.valueDelivered): const ItemDecision(
        included: false,
      ),
      'agenda.results': const ItemDecision(included: true, editedText: 'Our results together.'),
      'agenda.next': const ItemDecision(included: false),
    });

    expect(titles(result), isNot(contains('Value delivered')));
    expect('$result', contains('Our results together.'));
    expect('$result', isNot(contains('Agreed next steps')));
  });

  test('the brief holds everything, per its own section switches', () {
    final all = briefContent(pack, const {});
    expect(all.map((s) => s.kind), contains(ReviewSectionKind.billing));

    final without = briefContent(pack, {
      sectionDecisionKey(ReviewOutput.brief, ReviewSectionKind.billing): const ItemDecision(
        included: false,
      ),
    });
    expect(without.map((s) => s.kind), isNot(contains(ReviewSectionKind.billing)));
  });

  test('builds the internal brief PDF', () async {
    final bytes = await ReviewPdfBuilder().build(
      pack: pack,
      decisions: const {},
      amNotes: 'Call Finance first.',
      accountManager: 'Nadia Sinclair',
      approvedAt: DateTime(2026, 11, 2, 11),
    );

    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('a pack stored before the split is outdated and wholly internal', () {
    final json = pack.toJson()..remove('version');
    for (final section in json['sections'] as List<dynamic>) {
      for (final item in (section as Map<String, dynamic>)['items'] as List<dynamic>) {
        (item as Map<String, dynamic>).remove('audience');
      }
    }
    final old = ReviewPack.fromJson(json);

    expect(old.isOutdated, isTrue);
    expect(old.allItems.every((i) => i.audience == Audience.internalOnly), isTrue);
  });

  test('every account with tickets keeps a support slide, even after missed responses', () {
    final highmoor = ReviewGenerator(
      dataset: fixtures.dataset,
      export: fixtures.export,
      now: DateTime(2026, 11, 2),
    ).generate('C1159');

    final result = customerDeck(
      pack: highmoor,
      decisions: const {},
      preparedBy: 'x',
      date: DateTime(2026, 11, 2),
    );

    expect(titles(result), contains('Support summary'));
  });

  test('the brief lists the dates each source covers', () {
    final lines = sourceDateLines(pack);

    expect(lines, contains('Product usage (months): May 2025 to Oct 2026'));
    expect(lines, hasLength(DataSource.values.length));
    expect(ReviewPack.fromJson(pack.toJson()).sourceDates, hasLength(DataSource.values.length));
  });

  test('a source missing from the export is named, not left out', () {
    final partial = loadFixtures(only: DataSource.values.toSet()..remove(DataSource.nps));
    final p = ReviewGenerator(
      dataset: partial.dataset,
      export: partial.export,
      now: DateTime(2026, 11, 2),
    ).generate('C1273');

    expect(sourceDateLines(p), contains('NPS (responses): not in this export'));
  });

  test('records dated after the export date are pointed out', () {
    final late = ReviewPack(
      customerId: 'C1',
      customerName: 'x',
      exportId: 'e',
      exportDate: DateTime(2026, 10, 31),
      generatedAt: DateTime(2026, 11, 2),
      sections: const [],
      sourceDates: [
        SourceDates(
          source: DataSource.tickets,
          from: DateTime(2026, 7),
          to: DateTime(2026, 11, 2, 15, 48),
        ),
      ],
    );

    expect(sourceDateLines(late).first, contains('(includes records dated after the export date)'));
  });
}
