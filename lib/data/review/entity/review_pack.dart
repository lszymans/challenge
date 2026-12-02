import '../../dataset/data_source.dart';

enum ReviewSectionKind {
  snapshot,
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
    this.customerFacingByDefault = true,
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
    customerFacingByDefault: json['customer_facing'] as bool? ?? false,
    requiresExplicitApproval: json['requires_approval'] as bool? ?? false,
  );

  /// Stable within a pack, so AM decisions can be keyed by it.
  final String id;

  /// Generated in English: the pack is customer-facing business content, not UI text.
  final String text;
  final ItemTone tone;
  final List<EvidenceRef> evidence;

  /// Whether the item starts included in the customer-facing PDF.
  final bool customerFacingByDefault;
  final bool requiresExplicitApproval;

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'tone': tone.name,
    'evidence': [for (final e in evidence) e.toJson()],
    'customer_facing': customerFacingByDefault,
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
  const UsagePoint({required this.month, required this.utilisation, required this.logins});

  factory UsagePoint.fromJson(Map<String, dynamic> json) => UsagePoint(
    month: DateTime.parse(json['month'] as String),
    utilisation: (json['utilisation'] as num).toDouble(),
    logins: (json['logins'] as num).toInt(),
  );

  final DateTime month;
  final double utilisation;
  final int logins;

  Map<String, dynamic> toJson() => {
    'month': month.toIso8601String().substring(0, 10),
    'utilisation': utilisation,
    'logins': logins,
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
  );

  final String customerId;
  final String customerName;
  final String exportId;
  final DateTime exportDate;
  final DateTime generatedAt;
  final List<ReviewSection> sections;
  final List<UsagePoint> usageSeries;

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
  };
}
