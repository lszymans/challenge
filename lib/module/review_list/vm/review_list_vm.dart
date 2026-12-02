import 'package:injectable/injectable.dart';

import '../../../common/service/clock.dart';
import '../../../common/vm/base/base.dart';
import '../../../data/auth/auth_repository.dart';
import '../../../data/dataset/data_freshness.dart';
import '../../../data/dataset/entity/plan.dart';
import '../../../data/dataset/export_repository.dart';
import '../../../data/file/file_service.dart';
import '../../../data/review/entity/business_review.dart';
import '../../../data/review/review_repository.dart';
import '../entity/customer_row.dart';

@injectable
class ReviewListVm extends ViewModel {
  ReviewListVm(
    this._exportRepository,
    this._reviewRepository,
    this._auth,
    this._fileService,
    this._clock,
  );

  final IExportRepository _exportRepository;
  final IReviewRepository _reviewRepository;
  final IAuthRepository _auth;
  final IFileService _fileService;
  final IClock _clock;

  late final _loaded = createSignal<LoadedExport?>(null, name: 'loaded');
  ReadonlySignal<LoadedExport?> get loaded => _loaded;

  late final _isLoading = createSignal<bool>(true, name: 'isLoading');
  ReadonlySignal<bool> get isLoading => _isLoading;

  late final _loadError = createSignal<String?>(null, name: 'loadError');
  ReadonlySignal<String?> get loadError => _loadError;

  late final _showAll = createSignal<bool>(false, name: 'showAll');

  late final _query = createSignal<String>('', name: 'query');
  ReadonlySignal<String> get query => _query;

  late final _enterpriseOnly = createSignal<bool>(false, name: 'enterpriseOnly');
  ReadonlySignal<bool> get enterpriseOnly => _enterpriseOnly;

  late final _filter = createSignal<ReviewFilter>(ReviewFilter.noReview, name: 'filter');
  ReadonlySignal<ReviewFilter> get filter => _filter;

  late final _reviews = createSignal<Map<String, CustomerReviews>>(const {}, name: 'reviews');

  late final _reviewsError = createSignal<String?>(null, name: 'reviewsError');
  ReadonlySignal<String?> get reviewsError => _reviewsError;

  late final downloadErrorEvent = createEvent<String>();
  late final deleteErrorEvent = createEvent<String>();

  late final ReadonlySignal<DataFreshness?> freshness = createComputed(() {
    final loaded = _loaded.value;
    return loaded == null ? null : DataFreshness.of(loaded.export, _clock.now());
  });

  String get _userName => _auth.currentUser?.fullName ?? '';

  /// False for people who own no account (Head of CS): they always see everything.
  late final ReadonlySignal<bool> hasOwnAccounts = createComputed(() {
    final customers = _loaded.value?.dataset.customers ?? const [];
    return customers.any((c) => c.isActive && c.accountManager == _userName);
  });

  late final ReadonlySignal<bool> showAll = createComputed(
    () => _showAll.value || !hasOwnAccounts.value,
  );

  late final ReadonlySignal<List<CustomerRow>> rows = createComputed(() {
    final loaded = _loaded.value;
    if (loaded == null) return const [];
    final all = showAll.value;
    final dataset = loaded.dataset;
    final today = dateOnly(_clock.now());
    final query = _query.value.trim().toLowerCase();
    final reviews = _reviews.value;
    final filter = _filter.value;

    // Enterprise accounts are the CS-4 core scope, so they come first, then by ARR.
    return [
      for (final c in dataset.customers)
        if (c.isActive &&
            (all || c.accountManager == _userName) &&
            filter.matches(reviews[c.id]) &&
            (!_enterpriseOnly.value || c.plan == Plan.enterprise) &&
            (query.isEmpty ||
                c.name.toLowerCase().contains(query) ||
                c.id.toLowerCase().contains(query)))
          CustomerRow(
            customer: c,
            daysToRenewal: c.renewalDate?.difference(today).inDays,
            pastDueInvoices: dataset.invoicesOf(c.id).where((i) => i.isPastDuePerRecords).length,
            // The approved view shows the approval and its files, not a newer draft.
            latestReview: filter == ReviewFilter.approved
                ? reviews[c.id]?.approved
                : reviews[c.id]?.latest,
          ),
    ]..sort((a, b) {
      final aEnt = a.customer.plan == Plan.enterprise ? 0 : 1;
      final bEnt = b.customer.plan == Plan.enterprise ? 0 : 1;
      if (aEnt != bEnt) return aEnt - bEnt;
      return b.customer.currentArr.compareTo(a.customer.currentArr);
    });
  });

  @override
  void onCreate() => load();

  /// Drafts and approvals change on the review page, so statuses are reloaded on return.
  @override
  void onRouteVisible() => launch(_loadReviews);

  void deleteDraft(BusinessReview review) => launch(() async {
    try {
      await _reviewRepository.deleteDraft(review.id);
    } catch (e) {
      deleteErrorEvent.emit('$e');
    }
    await _loadReviews();
  });

  void load({bool refresh = false}) => launch(() async {
    _isLoading.value = true;
    _loadError.value = null;
    try {
      _loaded.value = await _exportRepository.loadLatest(refresh: refresh);
      await _loadReviews();
    } catch (e) {
      _loadError.value = '$e';
    } finally {
      _isLoading.value = false;
    }
  });

  // Project convention: ViewModel state changes go through setXyz() methods.
  // ignore: use_setters_to_change_properties
  void setQuery(String value) => _query.value = value;

  // Project convention: ViewModel state changes go through setXyz() methods.
  // ignore: use_setters_to_change_properties
  void setEnterpriseOnly({required bool value}) => _enterpriseOnly.value = value;

  // Project convention: ViewModel state changes go through setXyz() methods.
  // ignore: use_setters_to_change_properties
  void setShowAll({required bool value}) => _showAll.value = value;

  // Project convention: ViewModel state changes go through setXyz() methods.
  // ignore: use_setters_to_change_properties
  void setFilter(ReviewFilter value) => _filter.value = value;

  void download(ReviewFile file) => launch(() async {
    try {
      final bytes = await _reviewRepository.downloadFile(file.path);
      await _fileService.download(bytes, file.fileName);
    } catch (e) {
      downloadErrorEvent.emit('$e');
    }
  });

  Future<void> _loadReviews() async {
    _reviewsError.value = null;
    try {
      _reviews.value = await _reviewRepository.byCustomer();
    } catch (e) {
      _reviews.value = const {};
      _reviewsError.value = '$e';
    }
  }
}
