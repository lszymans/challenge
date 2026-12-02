import 'package:injectable/injectable.dart';

import '../../../common/service/clock.dart';
import '../../../common/vm/base/base.dart';
import '../../../data/dataset/data_freshness.dart';
import '../../../data/dataset/entity/plan.dart';
import '../../../data/dataset/export_repository.dart';
import '../../../data/file/file_service.dart';
import '../../../data/local_storage/local_storage_service.dart';
import '../../../data/review/entity/business_review.dart';
import '../../../data/review/review_repository.dart';
import '../entity/customer_row.dart';

@injectable
class ReviewListVm extends ViewModel {
  ReviewListVm(
    this._exportRepository,
    this._reviewRepository,
    this._localStorage,
    this._fileService,
    this._clock,
  );

  final IExportRepository _exportRepository;
  final IReviewRepository _reviewRepository;
  final ILocalStorageService _localStorage;
  final IFileService _fileService;
  final IClock _clock;

  late final _loaded = createSignal<LoadedExport?>(null, name: 'loaded');
  ReadonlySignal<LoadedExport?> get loaded => _loaded;

  late final _isLoading = createSignal<bool>(true, name: 'isLoading');
  ReadonlySignal<bool> get isLoading => _isLoading;

  late final _loadError = createSignal<String?>(null, name: 'loadError');
  ReadonlySignal<String?> get loadError => _loadError;

  late final _selectedAm = createSignal<String?>(null, name: 'selectedAm');
  ReadonlySignal<String?> get selectedAm => _selectedAm;

  late final _query = createSignal<String>('', name: 'query');
  ReadonlySignal<String> get query => _query;

  late final _enterpriseOnly = createSignal<bool>(false, name: 'enterpriseOnly');
  ReadonlySignal<bool> get enterpriseOnly => _enterpriseOnly;

  late final _reviews = createSignal<Map<String, BusinessReview>>(const {}, name: 'reviews');

  late final _reviewsError = createSignal<String?>(null, name: 'reviewsError');
  ReadonlySignal<String?> get reviewsError => _reviewsError;

  late final downloadErrorEvent = createEvent<String>();
  late final deleteErrorEvent = createEvent<String>();

  late final ReadonlySignal<DataFreshness?> freshness = createComputed(() {
    final loaded = _loaded.value;
    return loaded == null ? null : DataFreshness.of(loaded.export, _clock.now());
  });

  /// AM names as they appear on active customers in the export.
  late final ReadonlySignal<List<String>> accountManagers = createComputed(() {
    final customers = _loaded.value?.dataset.customers ?? const [];
    return {
      for (final c in customers)
        if (c.isActive && c.accountManager.isNotEmpty) c.accountManager,
    }.toList()..sort();
  });

  late final ReadonlySignal<List<CustomerRow>> rows = createComputed(() {
    final loaded = _loaded.value;
    final am = _selectedAm.value;
    if (loaded == null || am == null) return const [];
    final dataset = loaded.dataset;
    final today = dateOnly(_clock.now());
    final query = _query.value.trim().toLowerCase();
    final reviews = _reviews.value;

    // Enterprise accounts are the CS-4 core scope, so they come first, then by ARR.
    return [
      for (final c in dataset.customers)
        if (c.isActive &&
            c.accountManager == am &&
            (!_enterpriseOnly.value || c.plan == Plan.enterprise) &&
            (query.isEmpty ||
                c.name.toLowerCase().contains(query) ||
                c.id.toLowerCase().contains(query)))
          CustomerRow(
            customer: c,
            daysToRenewal: c.renewalDate?.difference(today).inDays,
            pastDueInvoices: dataset.invoicesOf(c.id).where((i) => i.isPastDuePerRecords).length,
            latestReview: reviews[c.id],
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
  void onRouteVisible() {
    final am = _selectedAm.value;
    if (am != null) launch(() => _loadReviews(am));
  }

  void deleteDraft(BusinessReview review) => launch(() async {
    try {
      await _reviewRepository.deleteDraft(review.id);
    } catch (e) {
      deleteErrorEvent.emit('$e');
    }
    final am = _selectedAm.value;
    if (am != null) await _loadReviews(am);
  });

  void load({bool refresh = false}) => launch(() async {
    _isLoading.value = true;
    _loadError.value = null;
    try {
      _loaded.value = await _exportRepository.loadLatest(refresh: refresh);
      final saved = await _localStorage.getSelectedAccountManager();
      if (saved != null && accountManagers.value.contains(saved)) {
        _selectedAm.value = saved;
        await _loadReviews(saved);
      }
    } catch (e) {
      _loadError.value = '$e';
    } finally {
      _isLoading.value = false;
    }
  });

  void selectAccountManager(String name) => launch(() async {
    _selectedAm.value = name;
    await _localStorage.setSelectedAccountManager(name);
    await _loadReviews(name);
  });

  // Project convention: ViewModel state changes go through setXyz() methods.
  // ignore: use_setters_to_change_properties
  void setQuery(String value) => _query.value = value;

  // Project convention: ViewModel state changes go through setXyz() methods.
  // ignore: use_setters_to_change_properties
  void setEnterpriseOnly({required bool value}) => _enterpriseOnly.value = value;

  void downloadPdf(BusinessReview review) => launch(() async {
    final path = review.pdfPath;
    if (path == null) return;
    try {
      final bytes = await _reviewRepository.downloadPdf(path);
      await _fileService.download(bytes, review.pdfFileName);
    } catch (e) {
      downloadErrorEvent.emit('$e');
    }
  });

  Future<void> _loadReviews(String am) async {
    _reviewsError.value = null;
    try {
      _reviews.value = await _reviewRepository.latestForAccountManager(am);
    } catch (e) {
      _reviews.value = const {};
      _reviewsError.value = '$e';
    }
  }
}
