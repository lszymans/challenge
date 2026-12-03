import 'package:challenge/common/service/clock.dart';
import 'package:challenge/data/auth/auth_repository.dart';
import 'package:challenge/data/dataset/export_repository.dart';
import 'package:challenge/data/file/file_service.dart';
import 'package:challenge/data/review/entity/business_review.dart';
import 'package:challenge/data/review/entity/review_pack.dart';
import 'package:challenge/data/review/review_repository.dart';
import 'package:challenge/module/review/service/deck_builder.dart';
import 'package:challenge/module/review/service/review_assistant.dart';
import 'package:challenge/module/review/service/review_pdf_builder.dart';
import 'package:challenge/module/review/vm/review_vm.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helper/fixtures.dart';

class _MockExports extends Mock implements IExportRepository {}

class _MockReviews extends Mock implements IReviewRepository {}

class _MockAuth extends Mock implements IAuthRepository {}

class _MockFiles extends Mock implements IFileService {}

class _MockDeck extends Mock implements IDeckBuilder {}

class _MockAssistant extends Mock implements IReviewAssistant {}

class _MockPdf extends Mock implements IReviewPdfBuilder {}

class _FixedClock implements IClock {
  _FixedClock(this.value);

  DateTime value;

  @override
  DateTime now() => value;
}

BusinessReview _draftFrom(ReviewPack pack, DateTime openedAt) => BusinessReview(
  id: 'rev-1',
  customerId: pack.customerId,
  customerName: pack.customerName,
  accountManager: 'Nadia Sinclair',
  exportId: pack.exportId,
  status: ReviewStatus.draft,
  pack: pack,
  decisions: const {},
  amNotes: '',
  openedAt: openedAt,
  approvedAt: null,
  approvedBy: null,
  pdfPath: null,
  createdAt: openedAt,
);

void main() {
  late _MockExports exports;
  late _MockReviews reviews;
  late _MockAuth auth;
  late _MockFiles files;
  late _MockPdf pdf;
  late _MockDeck deck;
  late _FixedClock clock;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(
      ReviewPack(
        customerId: '',
        customerName: '',
        exportId: '',
        exportDate: DateTime(2026),
        generatedAt: DateTime(2026),
        sections: const [],
      ),
    );
    registerFallbackValue(
      _draftFrom(
        ReviewPack(
          customerId: '',
          customerName: '',
          exportId: '',
          exportDate: DateTime(2026),
          generatedAt: DateTime(2026),
          sections: const [],
        ),
        DateTime(2026),
      ),
    );
  });

  setUp(() {
    exports = _MockExports();
    reviews = _MockReviews();
    auth = _MockAuth();
    files = _MockFiles();
    pdf = _MockPdf();
    deck = _MockDeck();
    clock = _FixedClock(DateTime(2026, 11, 2, 10));

    final fixtures = loadFixtures();
    when(() => exports.loadLatest()).thenAnswer(
      (_) async => LoadedExport(export: fixtures.export, dataset: fixtures.dataset),
    );
    when(() => reviews.listForCustomer(any())).thenAnswer((_) async => []);
    when(
      () => reviews.createDraft(
        pack: any(named: 'pack'),
        accountManager: any(named: 'accountManager'),
        openedAt: any(named: 'openedAt'),
      ),
    ).thenAnswer(
      (inv) async => _draftFrom(
        inv.namedArguments[#pack] as ReviewPack,
        inv.namedArguments[#openedAt] as DateTime,
      ),
    );
    // Maria covers C1273, which belongs to Nadia Sinclair.
    when(() => auth.currentUser).thenReturn(
      const AppUser(id: 'u', email: 'm@x', fullName: 'Maria Yardley', role: 'account_manager'),
    );
  });

  ReviewVm createVm() =>
      ReviewVm('C1273', exports, reviews, auth, files, pdf, deck, _MockAssistant(), clock);

  Future<ReviewVm> readyVm() async {
    final vm = createVm()..load();
    await pumpEventQueue();
    expect(vm.phase.value, ReviewPhase.ready);
    return vm;
  }

  test('drafts a pack and stores it as a draft', () async {
    final vm = await readyVm();

    expect(vm.pack.value!.customerId, 'C1273');
    verify(
      () => reviews.createDraft(
        pack: any(named: 'pack'),
        accountManager: 'Nadia Sinclair',
        openedAt: DateTime(2026, 11, 2, 10),
      ),
    ).called(1);
  });

  test('cannot approve until every flagged item is acknowledged', () async {
    final vm = await readyVm();
    final flagged = vm.pendingChecks.value;

    expect(flagged, isNotEmpty);
    expect(vm.canApprove.value, isFalse);

    // Excluding is not enough: the item still needs the AM's check.
    vm.setIncluded(flagged.first, included: false);
    expect(vm.canApprove.value, isFalse);

    for (final item in flagged) {
      vm.setAcknowledged(item, acknowledged: true);
    }
    expect(vm.pendingChecks.value, isEmpty);
    expect(vm.canApprove.value, isTrue);
  });

  test('approving builds the PDF from decisions, stores it and records review time', () async {
    final vm = await readyVm();
    for (final item in vm.pendingChecks.value) {
      vm.setAcknowledged(item, acknowledged: true);
    }
    clock.value = DateTime(2026, 11, 2, 10, 18);
    final bytes = Uint8List.fromList([1, 2, 3]);
    when(
      () => pdf.build(
        pack: any(named: 'pack'),
        decisions: any(named: 'decisions'),
        amNotes: any(named: 'amNotes'),
        accountManager: any(named: 'accountManager'),
        approvedAt: any(named: 'approvedAt'),
      ),
    ).thenAnswer((_) async => bytes);
    when(
      () => deck.build(
        pack: any(named: 'pack'),
        decisions: any(named: 'decisions'),
        accountManager: any(named: 'accountManager'),
        approvedAt: any(named: 'approvedAt'),
      ),
    ).thenAnswer((_) async => bytes);
    when(
      () => reviews.approve(
        review: any(named: 'review'),
        decisions: any(named: 'decisions'),
        amNotes: any(named: 'amNotes'),
        briefBytes: any(named: 'briefBytes'),
        deckBytes: any(named: 'deckBytes'),
        approvedBy: any(named: 'approvedBy'),
        approvedAt: any(named: 'approvedAt'),
      ),
    ).thenAnswer((inv) async {
      final review = inv.namedArguments[#review] as BusinessReview;
      return BusinessReview(
        id: review.id,
        customerId: review.customerId,
        customerName: review.customerName,
        accountManager: review.accountManager,
        exportId: review.exportId,
        status: ReviewStatus.approved,
        pack: review.pack,
        decisions: inv.namedArguments[#decisions] as Map<String, ItemDecision>,
        amNotes: '',
        openedAt: review.openedAt,
        approvedAt: inv.namedArguments[#approvedAt] as DateTime,
        approvedBy: inv.namedArguments[#approvedBy] as String,
        pdfPath: null,
        briefPath: 'rev-1/brief.pdf',
        deckPath: 'rev-1/deck.pptx',
        createdAt: review.createdAt,
      );
    });
    when(() => files.download(any(), any())).thenAnswer((_) async {});
    Duration? reported;
    vm.approvedEvent.stream.listen((d) => reported = d);

    vm.approve();
    await pumpEventQueue();

    expect(vm.isApproved.value, isTrue);
    expect(reported, const Duration(minutes: 18));
    verify(() => files.download(bytes, any(that: endsWith('.pdf')))).called(1);
    verify(() => files.download(bytes, any(that: endsWith('.pptx')))).called(1);
    final decisions =
        verify(
              () => pdf.build(
                pack: any(named: 'pack'),
                decisions: captureAny(named: 'decisions'),
                amNotes: any(named: 'amNotes'),
                accountManager: 'Maria Yardley',
                approvedAt: any(named: 'approvedAt'),
              ),
            ).captured.single
            as Map<String, ItemDecision>;
    expect(decisions.values.where((d) => d.acknowledged), isNotEmpty);
  });

  test('stale data asks the AM before drafting', () async {
    clock.value = DateTime(2026, 11, 12, 10);
    final vm = createVm()..load();
    await pumpEventQueue();

    expect(vm.phase.value, ReviewPhase.confirmStaleData);
    // The dialog needs the export, or its banner reads "No data imported yet".
    expect(vm.export.value, isNotNull);
    verifyNever(
      () => reviews.createDraft(
        pack: any(named: 'pack'),
        accountManager: any(named: 'accountManager'),
        openedAt: any(named: 'openedAt'),
      ),
    );

    vm.continueWithStaleData();
    await pumpEventQueue();
    expect(vm.phase.value, ReviewPhase.ready);
    expect(
      vm.pack.value!.sections.firstWhere((s) => s.kind == ReviewSectionKind.billing).isStale,
      isTrue,
    );
  });

  test('deleting the only draft closes the page without drafting a new one', () async {
    when(() => reviews.deleteDraft(any())).thenAnswer((_) async {});
    final vm = await readyVm();
    var closed = false;
    vm.closedEvent.stream.listen((_) => closed = true);

    vm.deleteDraft(vm.review.value!);
    await pumpEventQueue();

    expect(closed, isTrue);
    expect(vm.history.value, isEmpty);
    verify(() => reviews.deleteDraft('rev-1')).called(1);
    verify(
      () => reviews.createDraft(
        pack: any(named: 'pack'),
        accountManager: any(named: 'accountManager'),
        openedAt: any(named: 'openedAt'),
      ),
    ).called(1);
  });

  test('a failed delete keeps the draft and reports the error', () async {
    when(() => reviews.deleteDraft(any())).thenThrow(StateError('no longer a draft'));
    final vm = await readyVm();
    String? error;
    vm.saveErrorEvent.stream.listen((e) => error = e);

    vm.deleteDraft(vm.review.value!);
    await pumpEventQueue();

    expect(vm.history.value, hasLength(1));
    expect(error, contains('no longer a draft'));
  });
}
