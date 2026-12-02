import 'package:intl/intl.dart';

import '../../../data/review/entity/business_review.dart';
import '../../../data/review/entity/review_pack.dart';

class ContentSection {
  const ContentSection({required this.kind, required this.lines});

  final ReviewSectionKind kind;
  final List<({ReviewItem item, String text})> lines;
}

String _textOf(ReviewItem item, Map<String, ItemDecision> decisions) {
  final edited = decisions[item.id]?.editedText?.trim() ?? '';
  return edited.isEmpty ? item.text : edited;
}

/// Everything for the AM, minus sections they switched off.
List<ContentSection> briefContent(ReviewPack pack, Map<String, ItemDecision> decisions) => [
  for (final section in pack.sections)
    if (section.items.isNotEmpty && isSectionIncluded(decisions, ReviewOutput.brief, section.kind))
      ContentSection(
        kind: section.kind,
        lines: [
          for (final item in section.items) (item: item, text: _textOf(item, decisions)),
        ],
      ),
];

/// The only sections a customer deck can contain, in slide order.
const deckSections = {
  ReviewSectionKind.snapshot: 'Your account',
  ReviewSectionKind.valueDelivered: 'Value delivered',
  ReviewSectionKind.usageAdoption: 'Adoption',
  ReviewSectionKind.support: 'Support summary',
  ReviewSectionKind.agenda: 'Proposed agenda',
};

/// The payload for the deck builder. It has no room for internal data: internal items are
/// dropped here whatever the stored decisions say.
Map<String, dynamic> customerDeck({
  required ReviewPack pack,
  required Map<String, ItemDecision> decisions,
  required String preparedBy,
  required DateTime date,
}) {
  final format = DateFormat('MMMM d, yyyy', 'en_US');
  final month = DateFormat('MMM yy', 'en_US');
  final series = pack.usageSeries.length <= 12
      ? pack.usageSeries
      : pack.usageSeries.sublist(pack.usageSeries.length - 12);

  Map<String, dynamic>? chart(ReviewSectionKind kind) {
    if (series.length < 2) return null;
    final labels = [for (final p in series) month.format(p.month)];
    return switch (kind) {
      ReviewSectionKind.valueDelivered => {
        'title': 'Payments collected per month',
        'type': 'bar',
        'labels': labels,
        'values': [for (final p in series) p.paymentsCollected],
        'format': r'$#,##0',
      },
      ReviewSectionKind.usageAdoption => {
        'title': 'Active seats as a share of licensed seats',
        'type': 'line',
        'labels': labels,
        'values': [for (final p in series) p.utilisation],
        'format': '0%',
      },
      _ => null,
    };
  }

  final slides = <Map<String, dynamic>>[];
  for (final entry in deckSections.entries) {
    if (!isSectionIncluded(decisions, ReviewOutput.deck, entry.key)) continue;
    final bullets = [
      for (final section in pack.sections.where((s) => s.kind == entry.key))
        for (final item in section.items)
          if (item.audience != Audience.internalOnly &&
              (decisions[item.id] ?? ItemDecision.initial(item)).included)
            _textOf(item, decisions),
    ];
    if (bullets.isEmpty) continue;
    slides.add({'title': entry.value, 'bullets': bullets, 'chart': ?chart(entry.key)});
  }

  return {
    'customerName': pack.customerName,
    'preparedBy': preparedBy,
    'date': format.format(date),
    'asOf': format.format(pack.exportDate),
    'slides': slides,
  };
}
