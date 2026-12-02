import 'package:injectable/injectable.dart';

import '../../../common/vm/base/base.dart';
import '../../../data/stats/stats_repository.dart';
import '../entity/review_stats.dart';

class StatsData {
  const StatsData({required this.stats, required this.reviews, required this.usage});

  final ReviewStats stats;
  final List<ReviewTiming> reviews;
  final List<AiUsage> usage;
}

@injectable
class StatsVm extends ViewModel {
  StatsVm(this._repository);

  final IStatsRepository _repository;

  late final _data = createSignal<StatsData?>(null, name: 'data');
  ReadonlySignal<StatsData?> get data => _data;

  late final _error = createSignal<String?>(null, name: 'error');
  ReadonlySignal<String?> get error => _error;

  @override
  void onCreate() => load();

  void load() => launch(() async {
    _error.value = null;
    try {
      final reviews = await _repository.approvedReviews();
      final usage = await _repository.aiUsage();
      _data.value = StatsData(
        stats: ReviewStats.of(reviews, usage),
        reviews: reviews,
        usage: usage,
      );
    } catch (e) {
      _error.value = '$e';
    }
  });
}
