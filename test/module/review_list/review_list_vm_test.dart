import 'package:challenge/common/service/clock.dart';
import 'package:challenge/data/auth/auth_repository.dart';
import 'package:challenge/data/dataset/export_repository.dart';
import 'package:challenge/data/file/file_service.dart';
import 'package:challenge/data/review/entity/business_review.dart';
import 'package:challenge/data/review/entity/review_pack.dart';
import 'package:challenge/data/review/review_repository.dart';
import 'package:challenge/module/review_list/entity/customer_row.dart';
import 'package:challenge/module/review_list/vm/review_list_vm.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helper/fixtures.dart';

class _MockExports extends Mock implements IExportRepository {}

class _MockReviews extends Mock implements IReviewRepository {}

class _MockAuth extends Mock implements IAuthRepository {}

class _MockFiles extends Mock implements IFileService {}

class _Clock implements IClock {
  @override
  DateTime now() => DateTime(2026, 11, 2);
}

void main() {
  final fixtures = loadFixtures();

  Future<ReviewListVm> vmFor(
    String name, {
    Map<String, CustomerReviews> statuses = const {},
  }) async {
    final exports = _MockExports();
    final reviews = _MockReviews();
    final auth = _MockAuth();
    when(exports.loadLatest).thenAnswer(
      (_) async => LoadedExport(export: fixtures.export, dataset: fixtures.dataset),
    );
    when(reviews.byCustomer).thenAnswer((_) async => statuses);
    when(() => auth.currentUser).thenReturn(
      AppUser(id: 'u', email: 'e', fullName: name, role: 'account_manager'),
    );
    final vm = ReviewListVm(exports, reviews, auth, _MockFiles(), _Clock())..load();
    await pumpEventQueue();
    return vm;
  }

  test('shows own accounts by default and everything with "All accounts"', () async {
    final vm = await vmFor('Nadia Sinclair');

    expect(vm.hasOwnAccounts.value, isTrue);
    expect(vm.rows.value.map((r) => r.customer.accountManager).toSet(), {'Nadia Sinclair'});

    vm.setShowAll(value: true);
    expect(vm.rows.value, hasLength(5));
  });

  test('someone without own accounts (Head of CS) sees everything', () async {
    final vm = await vmFor('Daniel Banerjee');

    expect(vm.hasOwnAccounts.value, isFalse);
    expect(vm.showAll.value, isTrue);
    expect(vm.rows.value, hasLength(5));
  });

  test('filters by review status, keeping an approval visible behind a newer draft', () async {
    BusinessReview review(String id, String customerId, ReviewStatus status) => BusinessReview(
      id: id,
      customerId: customerId,
      customerName: customerId,
      accountManager: 'x',
      exportId: 'e',
      status: status,
      pack: ReviewPack(
        customerId: customerId,
        customerName: customerId,
        exportId: 'e',
        exportDate: DateTime(2026),
        generatedAt: DateTime(2026),
        sections: const [],
      ),
      decisions: const {},
      amNotes: '',
      openedAt: DateTime(2026),
      approvedAt: null,
      approvedBy: null,
      pdfPath: null,
      createdAt: DateTime(2026),
    );
    final approved = review('a', 'C1159', ReviewStatus.approved);
    final vm = await vmFor(
      'Daniel Banerjee',
      statuses: {
        'C1159': (latest: review('b', 'C1159', ReviewStatus.draft), approved: approved),
        'C1273': (latest: review('c', 'C1273', ReviewStatus.draft), approved: null),
      },
    );
    Set<String> shown() => vm.rows.value.map((r) => r.customer.id).toSet();

    expect(vm.filter.value, ReviewFilter.noReview);
    expect(shown(), {'C1161', 'C1348', 'C1394'});

    vm.setFilter(ReviewFilter.drafts);
    expect(shown(), {'C1159', 'C1273'});

    vm.setFilter(ReviewFilter.approved);
    expect(shown(), {'C1159'});
    expect(vm.rows.value.single.latestReview, approved);

    vm.setFilter(ReviewFilter.all);
    expect(shown(), hasLength(5));
  });
}
