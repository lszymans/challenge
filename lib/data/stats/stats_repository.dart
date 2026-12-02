import 'package:injectable/injectable.dart';

import '../remote/supabase_data_source.dart';

/// An approved review, reduced to what the statistics need.
class ReviewTiming {
  const ReviewTiming({
    required this.customerId,
    required this.customerName,
    required this.approvedBy,
    required this.openedAt,
    required this.approvedAt,
  });

  factory ReviewTiming.fromJson(Map<String, dynamic> json) => ReviewTiming(
    customerId: json['customer_id'] as String,
    customerName: json['customer_name'] as String,
    approvedBy: json['approved_by'] as String? ?? '',
    openedAt: DateTime.parse(json['opened_at'] as String).toLocal(),
    approvedAt: DateTime.parse(json['approved_at'] as String).toLocal(),
  );

  final String customerId;
  final String customerName;
  final String approvedBy;
  final DateTime openedAt;
  final DateTime approvedAt;

  double get minutes => approvedAt.difference(openedAt).inSeconds / 60;
}

/// One billed Claude call.
class AiUsage {
  const AiUsage({
    required this.customerId,
    required this.calledBy,
    required this.model,
    required this.inputTokens,
    required this.outputTokens,
    required this.costUsd,
    required this.createdAt,
  });

  factory AiUsage.fromJson(Map<String, dynamic> json) => AiUsage(
    customerId: json['customer_id'] as String,
    calledBy: json['called_by'] as String,
    model: json['model'] as String,
    inputTokens: (json['input_tokens'] as num).toInt(),
    outputTokens: (json['output_tokens'] as num).toInt(),
    costUsd: (json['cost_usd'] as num?)?.toDouble(),
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );

  final String customerId;
  final String calledBy;
  final String model;
  final int inputTokens;
  final int outputTokens;
  final double? costUsd;
  final DateTime createdAt;
}

abstract class IStatsRepository {
  /// Newest first.
  Future<List<ReviewTiming>> approvedReviews();

  /// Newest first.
  Future<List<AiUsage>> aiUsage();
}

@Singleton(as: IStatsRepository)
class StatsRepository implements IStatsRepository {
  StatsRepository(this._remote);

  final SupabaseDataSource _remote;

  @override
  Future<List<ReviewTiming>> approvedReviews() async {
    final rows = await _remote.select(
      'business_reviews',
      column: 'status',
      value: 'approved',
      orderBy: 'approved_at',
    );
    return rows.map(ReviewTiming.fromJson).toList();
  }

  @override
  Future<List<AiUsage>> aiUsage() async {
    final rows = await _remote.select('ai_usage', orderBy: 'created_at');
    return rows.map(AiUsage.fromJson).toList();
  }
}
