import 'package:easy_debounce/easy_debounce.dart';
import 'package:injectable/injectable.dart';

import '../../../common/service/clock.dart';
import '../../../common/vm/base/base.dart';
import '../../../data/auth/auth_repository.dart';
import '../../../data/dataset/data_freshness.dart';
import '../../../data/dataset/entity/customer.dart';
import '../../../data/dataset/entity/data_export.dart';
import '../../../data/dataset/export_repository.dart';
import '../../../data/file/file_service.dart';
import '../../../data/review/entity/ai_suggestion.dart';
import '../../../data/review/entity/business_review.dart';
import '../../../data/review/entity/review_pack.dart';
import '../../../data/review/review_repository.dart';
import '../service/ai_apply.dart';
import '../service/ai_summary.dart';
import '../service/deck_builder.dart';
import '../service/review_assistant.dart';
import '../service/review_generator.dart';
import '../service/review_pdf_builder.dart';

enum ReviewPhase { loading, confirmStaleData, generating, ready, error }

@injectable
class ReviewVm extends ViewModel {
  ReviewVm(
    @factoryParam this.customerId,
    this._exportRepository,
    this._reviewRepository,
    this._auth,
    this._fileService,
    this._pdfBuilder,
    this._deckBuilder,
    this._assistant,
    this._clock,
  );

  final String? customerId;
  final IExportRepository _exportRepository;
  final IReviewRepository _reviewRepository;
  final IAuthRepository _auth;
  final IFileService _fileService;
  final IReviewPdfBuilder _pdfBuilder;
  final IDeckBuilder _deckBuilder;
  final IReviewAssistant _assistant;
  final IClock _clock;

  static const _autosaveDelay = Duration(milliseconds: 800);

  late final _phase = createSignal<ReviewPhase>(ReviewPhase.loading, name: 'phase');
  ReadonlySignal<ReviewPhase> get phase => _phase;

  late final _error = createSignal<String?>(null, name: 'error');
  ReadonlySignal<String?> get error => _error;

  late final _loaded = createSignal<LoadedExport?>(null, name: 'loaded');

  late final _review = createSignal<BusinessReview?>(null, name: 'review');
  ReadonlySignal<BusinessReview?> get review => _review;

  late final _history = createSignal<List<BusinessReview>>(const [], name: 'history');
  ReadonlySignal<List<BusinessReview>> get history => _history;

  late final _decisions = createSignal<Map<String, ItemDecision>>(const {}, name: 'decisions');
  ReadonlySignal<Map<String, ItemDecision>> get decisions => _decisions;

  late final _amNotes = createSignal<String>('', name: 'amNotes');
  ReadonlySignal<String> get amNotes => _amNotes;

  late final _isSaving = createSignal<bool>(false, name: 'isSaving');
  ReadonlySignal<bool> get isSaving => _isSaving;

  late final _isApproving = createSignal<bool>(false, name: 'isApproving');
  ReadonlySignal<bool> get isApproving => _isApproving;

  late final _isAsking = createSignal<bool>(false, name: 'isAsking');
  ReadonlySignal<bool> get isAsking => _isAsking;

  late final aiErrorEvent = createEvent<String>();
  late final saveErrorEvent = createEvent<String>();
  late final approvedEvent = createEvent<Duration>();

  /// The last review of this customer was deleted, so there is nothing left to show.
  late final closedEvent = createEvent<void>();

  late final ReadonlySignal<Customer?> customer = createComputed(
    () => _loaded.value?.dataset.customersById[customerId],
  );

  late final ReadonlySignal<DataExport?> export = createComputed(() => _loaded.value?.export);

  late final ReadonlySignal<DataFreshness?> freshness = createComputed(() {
    final loaded = _loaded.value;
    return loaded == null ? null : DataFreshness.of(loaded.export, _clock.now());
  });

  late final ReadonlySignal<ReviewPack?> pack = createComputed(() => _review.value?.pack);

  late final ReadonlySignal<bool> isApproved = createComputed(
    () => _review.value?.status == ReviewStatus.approved,
  );

  /// Items that block approval. Caution items start excluded from the customer PDF, so
  /// "excluded" cannot clear them: the AM must confirm they checked the evidence either way.
  late final ReadonlySignal<List<ReviewItem>> pendingChecks = createComputed(() {
    final pack = this.pack.value;
    if (pack == null) return const [];
    return [
      for (final item in pack.allItems)
        if (item.requiresExplicitApproval && _needsCheck(decisionFor(item))) item,
    ];
  });

  late final ReadonlySignal<bool> canApprove = createComputed(
    () =>
        _review.value != null &&
        !isApproved.value &&
        !(pack.value?.isOutdated ?? true) &&
        !_isApproving.value &&
        pendingChecks.value.isEmpty,
  );

  ItemDecision decisionFor(ReviewItem item) =>
      _decisions.value[item.id] ?? ItemDecision.initial(item);

  @override
  void onCreate() => load();

  @override
  void onDispose() => EasyDebounce.cancel(_debounceTag);

  String get _debounceTag => 'review-autosave-$customerId';

  void load() => launch(() async {
    _phase.value = ReviewPhase.loading;
    _error.value = null;
    try {
      final loaded = await _exportRepository.loadLatest();
      if (loaded == null) throw StateError('No data export has been imported yet.');
      _loaded.value = loaded;
      if (customer.value == null) {
        throw StateError(
          'Customer $customerId is not in the export of ${loaded.export.exportDate}.',
        );
      }

      final history = await _reviewRepository.listForCustomer(customerId!);
      _history.value = history;
      final resumable = history.where(
        (r) => r.status == ReviewStatus.draft && r.exportId == loaded.export.id,
      );
      if (resumable.isNotEmpty) {
        _show(resumable.first);
        return;
      }
      if (freshness.value?.needsWarning ?? false) {
        _phase.value = ReviewPhase.confirmStaleData;
        return;
      }
      await _generate();
    } catch (e) {
      _error.value = '$e';
      _phase.value = ReviewPhase.error;
    }
  });

  /// The AM chose to continue with the last export despite the warning.
  void continueWithStaleData() => launch(_generate);

  /// Drafts a fresh pack from the current export (keeps earlier drafts in history).
  void regenerate() => launch(_generate);

  void setIncluded(ReviewItem item, {required bool included}) =>
      _updateDecision(item, decisionFor(item).copyWith(included: included));

  void setAcknowledged(ReviewItem item, {required bool acknowledged}) =>
      _updateDecision(item, decisionFor(item).copyWith(acknowledged: acknowledged));

  bool isSectionOn(ReviewOutput output, ReviewSectionKind kind) =>
      isSectionIncluded(_decisions.value, output, kind);

  void setSectionIncluded(ReviewOutput output, ReviewSectionKind kind, {required bool included}) {
    if (isApproved.value) return;
    _decisions.value = {
      ..._decisions.value,
      sectionDecisionKey(output, kind): ItemDecision(included: included),
    };
    _scheduleAutosave();
  }

  void setEditedText(ReviewItem item, String text) =>
      _updateDecision(item, decisionFor(item).copyWith(editedText: text));

  void setAmNotes(String notes) {
    _amNotes.value = notes;
    _scheduleAutosave();
  }

  /// Exactly what asking Claude would send, so the AM can read it first. Null when this draft
  /// cannot ask: it is approved, outdated, or built from an older export than the loaded one.
  Map<String, dynamic>? aiRequest() {
    final loaded = _loaded.value;
    final review = _review.value;
    if (loaded == null || review == null || isApproved.value) return null;
    if (review.pack.isOutdated || review.exportId != loaded.export.id) return null;
    return anonymisedSummary(
      dataset: loaded.dataset,
      export: loaded.export,
      customerId: customerId!,
    );
  }

  void askClaude(Map<String, dynamic> request) => launch(() async {
    final review = _review.value;
    if (review == null || _isAsking.value) return;
    _isAsking.value = true;
    try {
      final suggestion = await _assistant.suggest(request, now: _clock.now());
      await _saveAi(review.id, [...review.aiCalls, suggestion], review.pack);
    } catch (e) {
      aiErrorEvent.emit('$e');
    } finally {
      _isAsking.value = false;
    }
  });

  void useSuggestion(AiPart part) => launch(() async {
    final review = _review.value;
    if (review == null || isApproved.value || review.aiCalls.isEmpty) return;
    try {
      final pack = applySuggestion(review.pack, review.aiCalls.last, part);
      // Replaced AI text must be checked again.
      final prefix = part == AiPart.ticketThemes ? 'support.ai.' : 'agenda.ai.';
      if (part != AiPart.watchOut) {
        _decisions.value = {..._decisions.value}..removeWhere((k, _) => k.startsWith(prefix));
        _scheduleAutosave();
      }
      await _saveAi(review.id, review.aiCalls, pack);
    } catch (e) {
      saveErrorEvent.emit('$e');
    }
  });

  Future<void> _saveAi(String id, List<AiSuggestion> calls, ReviewPack pack) async {
    final saved = await _reviewRepository.saveAi(id: id, calls: calls, pack: pack);
    _history.value = [
      for (final r in _history.value)
        if (r.id == id) saved else r,
    ];
    // The AM may have opened another review while waiting.
    if (_review.value?.id == id) _review.value = saved;
  }

  void approve() => launch(() async {
    final review = _review.value;
    if (review == null || !canApprove.value) return;
    EasyDebounce.cancel(_debounceTag);
    _isApproving.value = true;
    try {
      final approvedBy = _auth.currentUser!.fullName;
      final approvedAt = _clock.now();
      final brief = await _pdfBuilder.build(
        pack: review.pack,
        decisions: _decisions.value,
        amNotes: _amNotes.value,
        accountManager: approvedBy,
        approvedAt: approvedAt,
      );
      final deck = await _deckBuilder.build(
        pack: review.pack,
        decisions: _decisions.value,
        accountManager: approvedBy,
        approvedAt: approvedAt,
      );
      final approved = await _reviewRepository.approve(
        review: review,
        decisions: _decisions.value,
        amNotes: _amNotes.value,
        briefBytes: brief,
        deckBytes: deck,
        approvedBy: approvedBy,
        approvedAt: approvedAt,
      );
      _review.value = approved;
      _history.value = [approved, ..._history.value.where((r) => r.id != approved.id)];
      approvedEvent.emit(approved.reviewDuration ?? Duration.zero);
      await _fileService.download(brief, approved.brief!.fileName);
      await _fileService.download(deck, approved.deck!.fileName);
    } catch (e) {
      saveErrorEvent.emit('$e');
    } finally {
      _isApproving.value = false;
    }
  });

  void download(ReviewFile file) => launch(() async {
    try {
      final bytes = await _reviewRepository.downloadFile(file.path);
      await _fileService.download(bytes, file.fileName);
    } catch (e) {
      saveErrorEvent.emit('$e');
    }
  });

  void deleteDraft(BusinessReview review) => launch(() async {
    if (review.status != ReviewStatus.draft) return;
    final isCurrent = _review.value?.id == review.id;
    // A pending autosave would write to the row being deleted.
    if (isCurrent) EasyDebounce.cancel(_debounceTag);
    try {
      await _reviewRepository.deleteDraft(review.id);
    } catch (e) {
      saveErrorEvent.emit('$e');
      return;
    }
    _history.value = _history.value.where((r) => r.id != review.id).toList();
    if (!isCurrent) return;
    // Never redraft automatically here, or the deleted draft would seem to come back.
    if (_history.value.isNotEmpty) {
      _show(_history.value.first);
    } else {
      closedEvent.fire();
    }
  });

  /// Shows an earlier review from the history (read-only when approved).
  void open(BusinessReview review) => _show(review);

  Future<void> _generate() async {
    final loaded = _loaded.value;
    if (loaded == null) return;
    _phase.value = ReviewPhase.generating;
    try {
      final now = _clock.now();
      final pack = ReviewGenerator(
        dataset: loaded.dataset,
        export: loaded.export,
        now: now,
      ).generate(customerId!);
      final draft = await _reviewRepository.createDraft(
        pack: pack,
        // The account's owner, not whoever drafts it: AMs cover for each other.
        accountManager: customer.value!.accountManager,
        openedAt: now,
      );
      _history.value = [draft, ..._history.value];
      _show(draft);
    } catch (e) {
      _error.value = '$e';
      _phase.value = ReviewPhase.error;
    }
  }

  void _show(BusinessReview review) {
    _review.value = review;
    _decisions.value = review.decisions;
    _amNotes.value = review.amNotes;
    _phase.value = ReviewPhase.ready;
  }

  void _updateDecision(ReviewItem item, ItemDecision decision) {
    if (isApproved.value) return;
    _decisions.value = {..._decisions.value, item.id: decision};
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    if (isApproved.value) return;
    EasyDebounce.debounce(_debounceTag, _autosaveDelay, () => launch(_saveDraft));
  }

  Future<void> _saveDraft() async {
    final review = _review.value;
    if (review == null || isApproved.value) return;
    _isSaving.value = true;
    try {
      final saved = await _reviewRepository.saveDraft(
        id: review.id,
        decisions: _decisions.value,
        amNotes: _amNotes.value,
      );
      // Keep local edits made while saving; only the stored row is refreshed.
      _review.value = saved;
    } catch (e) {
      saveErrorEvent.emit('$e');
    } finally {
      _isSaving.value = false;
    }
  }

  static bool _needsCheck(ItemDecision decision) => !decision.acknowledged;
}
