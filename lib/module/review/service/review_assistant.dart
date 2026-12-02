import 'package:injectable/injectable.dart';

import '../../../data/remote/supabase_data_source.dart';
import '../../../data/review/entity/ai_suggestion.dart';

abstract class IReviewAssistant {
  /// Sends [summary] (see `anonymisedSummary`) to Claude through the `review-assist` function.
  Future<AiSuggestion> suggest(Map<String, dynamic> summary, {required DateTime now});
}

@Singleton(as: IReviewAssistant)
class ReviewAssistant implements IReviewAssistant {
  ReviewAssistant(this._remote);

  final SupabaseDataSource _remote;

  @override
  Future<AiSuggestion> suggest(Map<String, dynamic> summary, {required DateTime now}) async {
    final json = await _remote.invokeForJson('review-assist', summary);
    return AiSuggestion.fromJson({...json, 'requestedAt': now.toIso8601String()});
  }
}
