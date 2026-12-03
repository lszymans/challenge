import '../../dataset/data_source.dart';

enum ReviewSectionKind {
  snapshot,
  lastReview,
  valueDelivered,
  usageAdoption,
  support,
  billing,
  nps,
  winsConcerns,
  expansion,
  dataIssues,
  agenda;

  static ReviewSectionKind parse(String name) =>
      values.firstWhere((k) => k.name == name, orElse: () => dataIssues);
}

enum ItemTone {
  win,
  neutral,
  concern,

  /// Must be checked by the AM before it can be shared (billing, sensitive tickets...).
  caution;

  static ItemTone parse(String name) =>
      values.firstWhere((t) => t.name == name, orElse: () => neutral);
}

/// Who may see an item. Internal items can never be moved into the customer deck.
enum Audience {
  internalOnly,

  /// Off in the customer deck until the AM switches it on.
  customerOptional,
  customerDefault;

  /// Unknown values fall back to internal, so nothing leaks by accident.
  static Audience parse(String? name) =>
      values.firstWhere((a) => a.name == name, orElse: () => internalOnly);
}

/// The two documents produced from one pack.
enum ReviewOutput { brief, deck }

/// Claude's "watch out for" was one sentence before it became a list; stored data may be either.
List<String> stringList(Object? json) => switch (json) {
  final List<dynamic> list => [for (final s in list) '$s'],
  final String text when text.isNotEmpty => [text],
  _ => const [],
};

/// The record behind a statement, so the AM can check it instead of trusting the draft.
class EvidenceRef {
  const EvidenceRef({required this.source, required this.recordId, required this.summary});

  factory EvidenceRef.fromJson(Map<String, dynamic> json) => EvidenceRef(
    source: DataSource.byName(json['source'] as String? ?? ''),
    recordId: json['record_id'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
  );

  final DataSource? source;
  final String recordId;
  final String summary;

  Map<String, dynamic> toJson() => {
    'source': source?.name,
    'record_id': recordId,
    'summary': summary,
  };
}

class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.text,
    required this.tone,
    this.evidence = const [],
    this.audience = Audience.internalOnly,
    this.requiresExplicitApproval = false,
  });

  factory ReviewItem.fromJson(Map<String, dynamic> json) => ReviewItem(
    id: json['id'] as String,
    text: json['text'] as String,
    tone: ItemTone.parse(json['tone'] as String? ?? ''),
    evidence: [
      for (final e in json['evidence'] as List<dynamic>? ?? const [])
        EvidenceRef.fromJson(e as Map<String, dynamic>),
    ],
    audience: Audience.parse(json['audience'] as String?),
    requiresExplicitApproval: json['requires_approval'] as bool? ?? false,
  );

  /// Stable within a pack, so AM decisions can be keyed by it.
  final String id;

  /// Generated in English: the pack is customer-facing business content, not UI text.
  final String text;
  final ItemTone tone;
  final List<EvidenceRef> evidence;

  final Audience audience;
  final bool requiresExplicitApproval;

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'tone': tone.name,
    'evidence': [for (final e in evidence) e.toJson()],
    'audience': audience.name,
    'requires_approval': requiresExplicitApproval,
  };
}

class ReviewSection {
  const ReviewSection({
    required this.kind,
    required this.items,
    this.isStale = false,
    this.unavailableSources = const [],
    this.notes = const [],
  });

  factory ReviewSection.fromJson(Map<String, dynamic> json) => ReviewSection(
    kind: ReviewSectionKind.parse(json['kind'] as String? ?? ''),
    items: [
      for (final i in json['items'] as List<dynamic>? ?? const [])
        ReviewItem.fromJson(i as Map<String, dynamic>),
    ],
    isStale: json['is_stale'] as bool? ?? false,
    unavailableSources: [
      for (final s in json['unavailable_sources'] as List<dynamic>? ?? const [])
        ?DataSource.byName('$s'),
    ],
    notes: [for (final n in json['notes'] as List<dynamic>? ?? const []) '$n'],
  );

  ReviewSection withItems(List<ReviewItem> items) => ReviewSection(
    kind: kind,
    items: items,
    isStale: isStale,
    unavailableSources: unavailableSources,
    notes: notes,
  );

  final ReviewSectionKind kind;
  final List<ReviewItem> items;

  /// Built from an export older than a week; billing and open tickets must not be trusted.
  final bool isStale;

  /// Sources this section needs that the export did not include.
  final List<DataSource> unavailableSources;

  /// Definitions and assumptions behind the numbers (internal, shown to the AM).
  final List<String> notes;

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'items': [for (final i in items) i.toJson()],
    'is_stale': isStale,
    'unavailable_sources': [for (final s in unavailableSources) s.name],
    'notes': notes,
  };
}

class UsagePoint {
  const UsagePoint({
    required this.month,
    required this.utilisation,
    required this.logins,
    this.invoicesSent = 0,
    this.paymentsCollected = 0,
  });

  factory UsagePoint.fromJson(Map<String, dynamic> json) => UsagePoint(
    month: DateTime.parse(json['month'] as String),
    utilisation: (json['utilisation'] as num).toDouble(),
    logins: (json['logins'] as num).toInt(),
    invoicesSent: (json['invoices_sent'] as num?)?.toInt() ?? 0,
    paymentsCollected: (json['payments_collected'] as num?)?.toDouble() ?? 0,
  );

  final DateTime month;
  final double utilisation;
  final int logins;
  final int invoicesSent;
  final double paymentsCollected;

  Map<String, dynamic> toJson() => {
    'month': month.toIso8601String().substring(0, 10),
    'utilisation': utilisation,
    'logins': logins,
    'invoices_sent': invoicesSent,
    'payments_collected': paymentsCollected,
  };
}

/// The dates one source covers in the export a pack was built from.
class SourceDates {
  const SourceDates({required this.source, required this.from, required this.to});

  factory SourceDates.fromJson(Map<String, dynamic> json) => SourceDates(
    source: DataSource.byName(json['source'] as String? ?? ''),
    from: DateTime.tryParse(json['from'] as String? ?? ''),
    to: DateTime.tryParse(json['to'] as String? ?? ''),
  );

  /// Null if the pack names a source this version does not know.
  final DataSource? source;
  final DateTime? from;
  final DateTime? to;

  Map<String, dynamic> toJson() => {
    'source': source?.name,
    'from': from?.toIso8601String().substring(0, 10),
    'to': to?.toIso8601String().substring(0, 10),
  };
}

/// The drafted business review for one customer, built from one export.
class ReviewPack {
  const ReviewPack({
    required this.customerId,
    required this.customerName,
    required this.exportId,
    required this.exportDate,
    required this.generatedAt,
    required this.sections,
    this.usageSeries = const [],
    this.watchOut = '',
    this.aiWatchOut = const [],
    this.sourceDates = const [],
    this.version = currentVersion,
  });

  factory ReviewPack.fromJson(Map<String, dynamic> json) => ReviewPack(
    customerId: json['customer_id'] as String,
    customerName: json['customer_name'] as String,
    exportId: json['export_id'] as String,
    exportDate: DateTime.parse(json['export_date'] as String),
    generatedAt: DateTime.parse(json['generated_at'] as String),
    sections: [
      for (final s in json['sections'] as List<dynamic>? ?? const [])
        ReviewSection.fromJson(s as Map<String, dynamic>),
    ],
    usageSeries: [
      for (final p in json['usage_series'] as List<dynamic>? ?? const [])
        UsagePoint.fromJson(p as Map<String, dynamic>),
    ],
    watchOut: json['watch_out'] as String? ?? '',
    aiWatchOut: stringList(json['ai_watch_out']),
    sourceDates: [
      for (final s in json['source_dates'] as List<dynamic>? ?? const [])
        SourceDates.fromJson(s as Map<String, dynamic>),
    ],
    version: (json['version'] as num?)?.toInt() ?? 1,
  );

  /// Raised when the pack layout changes; older drafts must be redrafted before approval.
  static const currentVersion = 2;

  final String customerId;
  final String customerName;
  final String exportId;
  final DateTime exportDate;
  final DateTime generatedAt;
  final List<ReviewSection> sections;
  final List<UsagePoint> usageSeries;

  /// The risk in one line, for the AM only.
  final String watchOut;

  /// Claude's list of risks, shown next to (never instead of) the rule-based line.
  final List<String> aiWatchOut;

  /// One entry per source in the export; a source missing from it has no entry.
  final List<SourceDates> sourceDates;
  final int version;

  bool get isOutdated => version < currentVersion;

  ReviewPack copyWith({List<ReviewSection>? sections, List<String>? aiWatchOut}) => ReviewPack(
    customerId: customerId,
    customerName: customerName,
    exportId: exportId,
    exportDate: exportDate,
    generatedAt: generatedAt,
    sections: sections ?? this.sections,
    usageSeries: usageSeries,
    watchOut: watchOut,
    aiWatchOut: aiWatchOut ?? this.aiWatchOut,
    sourceDates: sourceDates,
    version: version,
  );

  Iterable<ReviewItem> get allItems => sections.expand((s) => s.items);

  int countTone(ItemTone tone) => allItems.where((i) => i.tone == tone).length;

  Map<String, dynamic> toJson() => {
    'customer_id': customerId,
    'customer_name': customerName,
    'export_id': exportId,
    'export_date': exportDate.toIso8601String().substring(0, 10),
    'generated_at': generatedAt.toUtc().toIso8601String(),
    'sections': [for (final s in sections) s.toJson()],
    'usage_series': [for (final p in usageSeries) p.toJson()],
    'watch_out': watchOut,
    'ai_watch_out': aiWatchOut,
    'source_dates': [for (final s in sourceDates) s.toJson()],
    'version': version,
  };
}
