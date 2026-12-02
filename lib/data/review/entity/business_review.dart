import 'ai_suggestion.dart';
import 'review_pack.dart';

enum ReviewStatus { draft, approved }

/// What the AM decided about one drafted item.
class ItemDecision {
  const ItemDecision({required this.included, this.editedText, this.acknowledged = false});

  factory ItemDecision.fromJson(Map<String, dynamic> json) => ItemDecision(
    included: json['included'] as bool? ?? false,
    editedText: json['edited_text'] as String?,
    acknowledged: json['acknowledged'] as bool? ?? false,
  );

  factory ItemDecision.initial(ReviewItem item) =>
      ItemDecision(included: item.audience == Audience.customerDefault);

  /// Whether the item goes into the customer deck. Ignored for internal items.
  final bool included;
  final String? editedText;

  /// The AM confirmed they checked the evidence (needed for items requiring approval).
  final bool acknowledged;

  ItemDecision copyWith({bool? included, String? editedText, bool? acknowledged}) => ItemDecision(
    included: included ?? this.included,
    editedText: editedText ?? this.editedText,
    acknowledged: acknowledged ?? this.acknowledged,
  );

  Map<String, dynamic> toJson() => {
    'included': included,
    'edited_text': editedText,
    'acknowledged': acknowledged,
  };
}

/// Section on/off per output is stored next to the item decisions under this key.
String sectionDecisionKey(ReviewOutput output, ReviewSectionKind kind) =>
    'section.${output.name}.${kind.name}';

bool isSectionIncluded(
  Map<String, ItemDecision> decisions,
  ReviewOutput output,
  ReviewSectionKind kind,
) => decisions[sectionDecisionKey(output, kind)]?.included ?? true;

/// A downloadable file of an approved review.
typedef ReviewFile = ({String path, String fileName});

/// A customer's newest review, and their newest approved one (a newer draft must not hide it).
typedef CustomerReviews = ({BusinessReview latest, BusinessReview? approved});

/// A row in `business_reviews`.
class BusinessReview {
  const BusinessReview({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.accountManager,
    required this.exportId,
    required this.status,
    required this.pack,
    required this.decisions,
    required this.amNotes,
    required this.openedAt,
    required this.approvedAt,
    required this.approvedBy,
    required this.pdfPath,
    required this.createdAt,
    this.briefPath,
    this.deckPath,
    this.aiCalls = const [],
  });

  factory BusinessReview.fromJson(Map<String, dynamic> json) {
    DateTime? time(String key) => DateTime.tryParse(json[key] as String? ?? '')?.toLocal();
    final rawDecisions = json['decisions'] as Map<String, dynamic>? ?? const {};
    return BusinessReview(
      id: json['id'] as String,
      customerId: json['customer_id'] as String,
      customerName: json['customer_name'] as String,
      accountManager: json['account_manager'] as String,
      exportId: json['export_id'] as String,
      status: json['status'] == 'approved' ? ReviewStatus.approved : ReviewStatus.draft,
      pack: ReviewPack.fromJson(json['pack'] as Map<String, dynamic>),
      decisions: {
        for (final e in rawDecisions.entries)
          e.key: ItemDecision.fromJson(e.value as Map<String, dynamic>),
      },
      amNotes: json['am_notes'] as String? ?? '',
      openedAt: time('opened_at') ?? DateTime.now(),
      approvedAt: time('approved_at'),
      approvedBy: json['approved_by'] as String?,
      pdfPath: json['pdf_path'] as String?,
      briefPath: json['brief_path'] as String?,
      deckPath: json['deck_path'] as String?,
      aiCalls: [
        for (final c in json['ai_calls'] as List<dynamic>? ?? const [])
          AiSuggestion.fromJson(c as Map<String, dynamic>),
      ],
      createdAt: time('created_at') ?? DateTime.now(),
    );
  }

  final String id;
  final String customerId;
  final String customerName;
  final String accountManager;
  final String exportId;
  final ReviewStatus status;
  final ReviewPack pack;
  final Map<String, ItemDecision> decisions;
  final String amNotes;
  final DateTime openedAt;
  final DateTime? approvedAt;
  final String? approvedBy;

  /// The single PDF of reviews approved before the brief/deck split.
  final String? pdfPath;
  final String? briefPath;
  final String? deckPath;

  /// Oldest first.
  final List<AiSuggestion> aiCalls;
  final DateTime createdAt;

  /// Time from opening the generated pack to approving it (the COO's timing test).
  Duration? get reviewDuration => approvedAt?.difference(openedAt);

  ItemDecision decisionFor(ReviewItem item) => decisions[item.id] ?? ItemDecision.initial(item);

  ReviewFile? get brief => _file(briefPath, 'Internal_brief', 'pdf');

  ReviewFile? get deck => _file(deckPath, 'Business_review', 'pptx');

  ReviewFile? get legacyPdf => _file(pdfPath, 'Business_review', 'pdf');

  ReviewFile? _file(String? path, String prefix, String extension) {
    if (path == null) return null;
    final date = (approvedAt ?? createdAt).toIso8601String().substring(0, 10);
    final name = customerName.replaceAll(RegExp('[^A-Za-z0-9]+'), '_');
    return (path: path, fileName: '${prefix}_${name}_$date.$extension');
  }
}
