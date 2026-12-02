import 'package:challenge/data/dataset/data_source.dart';
import 'package:challenge/data/review/entity/review_pack.dart';
import 'package:challenge/module/review/service/review_generator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helper/fixtures.dart';

void main() {
  final now = DateTime(2026, 11, 2, 10);

  ReviewPack generate(String customerId, {DateTime? at, Set<DataSource>? only}) {
    final fixtures = loadFixtures(only: only);
    return ReviewGenerator(
      dataset: fixtures.dataset,
      export: fixtures.export,
      now: at ?? now,
    ).generate(customerId);
  }

  ReviewSection section(ReviewPack pack, ReviewSectionKind kind) =>
      pack.sections.firstWhere((s) => s.kind == kind);

  Iterable<String> ids(ReviewPack pack) => pack.allItems.map((i) => i.id);

  group('straightforward account: Highmoor Creative (C1159)', () {
    final pack = generate('C1159');

    test('has every section in order and is not stale', () {
      expect(pack.sections.map((s) => s.kind), [
        ReviewSectionKind.snapshot,
        ReviewSectionKind.winsConcerns,
        ReviewSectionKind.lastReview,
        ReviewSectionKind.valueDelivered,
        ReviewSectionKind.usageAdoption,
        ReviewSectionKind.support,
        ReviewSectionKind.billing,
        ReviewSectionKind.nps,
        ReviewSectionKind.expansion,
        ReviewSectionKind.dataIssues,
        ReviewSectionKind.agenda,
      ]);
      expect(pack.sections.any((s) => s.isStale), isFalse);
      expect(pack.usageSeries, hasLength(18));
    });

    test('no billing caution and no sensitive tickets', () {
      expect(ids(pack).where((id) => id.startsWith('billing.pastDue')), isEmpty);
      expect(ids(pack).where((id) => id.startsWith('support.sensitive')), isEmpty);
      expect(ids(pack), contains('billing.clear'));
    });

    test('latest NPS is a win, and the multi-entity ask is covered by the plan', () {
      expect(ids(pack), contains('wins.nps'));
      final multiEntity = pack.allItems.firstWhere(
        (i) => i.id == 'expansion.ticket.T880836.multiEntity',
      );
      expect(multiEntity.text, contains('already includes'));
    });

    test('billing and ticket text are internal; value and agenda go to the customer', () {
      Audience of(String id) => pack.allItems.firstWhere((i) => i.id == id).audience;

      expect(of('billing.clear'), Audience.internalOnly);
      expect(of('snapshot.value'), Audience.internalOnly);
      expect(of('value.last12'), Audience.customerDefault);
      expect(of('agenda.next'), Audience.customerDefault);
    });

    test('nothing to watch out for is not called healthy', () {
      expect(pack.watchOut, 'Nothing flagged in the data.');
      expect(ids(pack), contains('lastReview.none'));
    });
  });

  group('overdue invoice: Jessop & Orwell Agency (C1273)', () {
    final pack = generate('C1273');
    final billing = section(pack, ReviewSectionKind.billing);

    test('overdue invoice is worded as per records and needs approval', () {
      final overdue = billing.items.firstWhere((i) => i.id == 'billing.pastDue.INV-25784');

      expect(
        overdue.text,
        startsWith('Overdue per records as of Oct 31, 2026; confirm with Finance before raising.'),
      );
      expect(overdue.text, contains('may already be paid'));
      expect(overdue.requiresExplicitApproval, isTrue);
      expect(overdue.audience, Audience.internalOnly);
      expect(overdue.evidence.map((e) => e.source), contains(DataSource.payments));
    });

    test('the unapplied receipt is shown as evidence to confirm with Finance', () {
      final unapplied = billing.items.where((i) => i.id.startsWith('billing.unapplied.'));

      expect(unapplied, hasLength(1));
      expect(unapplied.single.text, contains(r'$62,688 received Oct 17, 2026'));
      expect(unapplied.single.text, contains('Confirm with Finance'));
    });

    test('the watch-out line names the unconfirmed overdue invoice first, then NPS', () {
      expect(
        pack.watchOut,
        'Watch out for: invoice overdue per records (confirm with Finance); latest NPS 5.',
      );
    });

    test('low NPS is flagged as a concern', () {
      expect(ids(pack), contains('concerns.nps'));
      expect(ids(pack), contains('concerns.billing'));
    });
  });

  group('records disagree: Ellery Legal (C1348)', () {
    final pack = generate('C1348');

    test('cancellation leads the watch-out line', () {
      expect(pack.watchOut, startsWith('Watch out for: a ticket mentions cancellation'));
      expect(pack.watchOut, contains('ownership change'));
    });

    test('cancellation ticket is flagged, with the mis-tag hint', () {
      final item = pack.allItems.firstWhere((i) => i.id == 'support.sensitive.T880410');

      expect(item.text, contains('cancellation or non-renewal'));
      expect(item.text, contains('tagged "Billing", possibly mis-tagged'));
      expect(item.text, contains('marked solved'));
      expect(item.requiresExplicitApproval, isTrue);
    });

    test('the active CRM record vs the cancellation request is a data issue', () {
      final item = pack.allItems.firstWhere((i) => i.id == 'data.cancelButActive');

      expect(item.text, contains('Records disagree'));
      expect(item.evidence.single.recordId, 'T880410');
    });

    test('acquisition ticket is flagged and no NPS is "unknown", not a score', () {
      expect(
        pack.allItems.any(
          (i) => i.id.startsWith('support.sensitive.') && i.text.contains('acquisition'),
        ),
        isTrue,
      );
      expect(ids(pack), containsAll(['nps.none', 'data.noNps']));
    });

    test('written-off invoice is listed in billing, with the write-off date', () {
      final item = pack.allItems.firstWhere((i) => i.id == 'billing.writtenOff.INV-24416');

      expect(item.text, contains('was written off on Feb 14, 2026'));
    });
  });

  group('anomaly: Northgate Technology Services (C1394)', () {
    final pack = generate('C1394');

    test('Enterprise below the minimum seats is a data issue', () {
      final item = pack.allItems.firstWhere((i) => i.id == 'data.belowMinSeats');

      expect(item.text, contains('below the plan minimum of 20'));
    });
  });

  group('staleness and missing sources', () {
    test('an export older than a week marks billing and support stale', () {
      final pack = generate('C1273', at: DateTime(2026, 11, 12));

      expect(section(pack, ReviewSectionKind.billing).isStale, isTrue);
      expect(section(pack, ReviewSectionKind.support).isStale, isTrue);
      expect(section(pack, ReviewSectionKind.usageAdoption).isStale, isFalse);
      expect(
        pack.allItems.firstWhere((i) => i.id == 'billing.pastDue.INV-25784').text,
        startsWith('STALE: '),
      );
      expect(ids(pack), contains('data.stale'));
    });

    test('a missing source is reported instead of looking empty', () {
      final pack = generate(
        'C1159',
        only: DataSource.values.toSet()..remove(DataSource.tickets),
      );

      expect(section(pack, ReviewSectionKind.support).unavailableSources, [DataSource.tickets]);
      expect(ids(pack), contains('data.missingSources'));
    });

    test('an unknown customer is an error', () {
      expect(() => generate('C9999'), throwsArgumentError);
    });
  });

  test('pack survives a JSON round trip', () {
    final pack = generate('C1273');
    final copy = ReviewPack.fromJson(pack.toJson());

    expect(copy.toJson(), pack.toJson());
  });
}
