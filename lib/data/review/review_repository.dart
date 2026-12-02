import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../remote/supabase_data_source.dart';
import 'entity/ai_suggestion.dart';
import 'entity/business_review.dart';
import 'entity/review_pack.dart';

abstract class IReviewRepository {
  /// Reviews per customer id.
  Future<Map<String, CustomerReviews>> byCustomer();

  /// All reviews of a customer, newest first.
  Future<List<BusinessReview>> listForCustomer(String customerId);

  Future<BusinessReview> createDraft({
    required ReviewPack pack,
    required String accountManager,
    required DateTime openedAt,
  });

  Future<BusinessReview> saveDraft({
    required String id,
    required Map<String, ItemDecision> decisions,
    required String amNotes,
  });

  /// Stores the internal brief and the customer deck, and marks the review approved.
  Future<BusinessReview> approve({
    required BusinessReview review,
    required Map<String, ItemDecision> decisions,
    required String amNotes,
    required Uint8List briefBytes,
    required Uint8List deckBytes,
    required String approvedBy,
    required DateTime approvedAt,
  });

  Future<Uint8List> downloadFile(String path);

  /// Stores the Claude calls of a draft, and the pack with any suggestion the AM took.
  Future<BusinessReview> saveAi({
    required String id,
    required List<AiSuggestion> calls,
    required ReviewPack pack,
  });

  /// Deletes a draft. Approved reviews are the record of what was shared and are never deleted:
  /// throws [StateError] if the review is no longer a draft.
  Future<void> deleteDraft(String id);
}

@Singleton(as: IReviewRepository)
class ReviewRepository implements IReviewRepository {
  ReviewRepository(this._remote);

  static const table = 'business_reviews';
  static const bucket = 'review-reports';

  final SupabaseDataSource _remote;

  @override
  Future<Map<String, CustomerReviews>> byCustomer() async {
    // Newest first, so the first one seen per customer is the latest.
    final rows = await _remote.select(table, orderBy: 'created_at');
    final result = <String, CustomerReviews>{};
    for (final row in rows) {
      final review = BusinessReview.fromJson(row);
      final approved = review.status == ReviewStatus.approved ? review : null;
      result.update(
        review.customerId,
        (known) => (latest: known.latest, approved: known.approved ?? approved),
        ifAbsent: () => (latest: review, approved: approved),
      );
    }
    return result;
  }

  @override
  Future<List<BusinessReview>> listForCustomer(String customerId) async {
    final rows = await _remote.select(
      table,
      column: 'customer_id',
      value: customerId,
      orderBy: 'created_at',
    );
    return rows.map(BusinessReview.fromJson).toList();
  }

  @override
  Future<BusinessReview> createDraft({
    required ReviewPack pack,
    required String accountManager,
    required DateTime openedAt,
  }) async {
    final row = await _remote.insert(table, {
      'customer_id': pack.customerId,
      'customer_name': pack.customerName,
      'account_manager': accountManager,
      'export_id': pack.exportId,
      'status': ReviewStatus.draft.name,
      'pack': pack.toJson(),
      'opened_at': openedAt.toUtc().toIso8601String(),
    });
    return BusinessReview.fromJson(row);
  }

  @override
  Future<BusinessReview> saveDraft({
    required String id,
    required Map<String, ItemDecision> decisions,
    required String amNotes,
  }) async {
    final row = await _remote.update(table, id, {
      'decisions': {for (final e in decisions.entries) e.key: e.value.toJson()},
      'am_notes': amNotes,
    });
    return BusinessReview.fromJson(row);
  }

  @override
  Future<BusinessReview> approve({
    required BusinessReview review,
    required Map<String, ItemDecision> decisions,
    required String amNotes,
    required Uint8List briefBytes,
    required Uint8List deckBytes,
    required String approvedBy,
    required DateTime approvedAt,
  }) async {
    final briefPath = '${review.id}/brief.pdf';
    final deckPath = '${review.id}/deck.pptx';
    await _remote.uploadFile(bucket, briefPath, briefBytes, 'application/pdf');
    await _remote.uploadFile(
      bucket,
      deckPath,
      deckBytes,
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    );
    final row = await _remote.update(table, review.id, {
      'decisions': {for (final e in decisions.entries) e.key: e.value.toJson()},
      'am_notes': amNotes,
      'status': ReviewStatus.approved.name,
      'approved_at': approvedAt.toUtc().toIso8601String(),
      'approved_by': approvedBy,
      'brief_path': briefPath,
      'deck_path': deckPath,
    });
    return BusinessReview.fromJson(row);
  }

  @override
  Future<BusinessReview> saveAi({
    required String id,
    required List<AiSuggestion> calls,
    required ReviewPack pack,
  }) async {
    final row = await _remote.update(table, id, {
      'ai_calls': [for (final c in calls) c.toJson()],
      'pack': pack.toJson(),
    });
    return BusinessReview.fromJson(row);
  }

  @override
  Future<Uint8List> downloadFile(String path) => _remote.downloadFile(bucket, path);

  @override
  Future<void> deleteDraft(String id) async {
    final deleted = await _remote.deleteWhere(
      table,
      id,
      column: 'status',
      value: ReviewStatus.draft.name,
    );
    if (!deleted) throw StateError('This review is no longer a draft, or was already deleted.');
  }
}
