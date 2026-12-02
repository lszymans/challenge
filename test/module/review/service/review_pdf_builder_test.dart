import 'package:challenge/data/review/entity/business_review.dart';
import 'package:challenge/data/review/entity/review_pack.dart';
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

  test('by default the customer sees no billing, ticket or data-issue items', () {
    final content = customerFacingContent(pack, const {});
    final kinds = content.map((s) => s.kind);

    expect(kinds, isNot(contains(ReviewSectionKind.billing)));
    expect(kinds, isNot(contains(ReviewSectionKind.dataIssues)));
    expect(content.expand((s) => s.lines).join('\n'), isNot(contains('Overdue')));
    expect(kinds, contains(ReviewSectionKind.agenda));
  });

  test('AM decisions are applied: exclusions, inclusions and edited text', () {
    final overdue = pack.allItems.firstWhere((i) => i.id == 'billing.pastDue.INV-25784');
    final content = customerFacingContent(pack, {
      'value.last12': const ItemDecision(included: false),
      'agenda.results': const ItemDecision(included: true, editedText: 'Our results together.'),
      overdue.id: const ItemDecision(included: true, acknowledged: true),
    });
    final text = content.expand((s) => s.lines).join('\n');

    expect(text, isNot(contains('collected')));
    expect(text, contains('Our results together.'));
    expect(text, contains('Overdue per records as of'));
  });

  test('builds a PDF document', () async {
    final bytes = await ReviewPdfBuilder().build(
      pack: pack,
      decisions: const {},
      accountManager: 'Nadia Sinclair',
      approvedAt: DateTime(2026, 11, 2, 11),
    );

    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
