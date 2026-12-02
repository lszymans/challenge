import 'package:challenge/data/remote/supabase_data_source.dart';
import 'package:challenge/data/review/review_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements SupabaseDataSource {}

void main() {
  late _MockRemote remote;

  setUp(() => remote = _MockRemote());

  Future<bool> delete() =>
      remote.deleteWhere('business_reviews', 'r1', column: 'status', value: 'draft');

  test('deletes only while the review is still a draft', () async {
    when(delete).thenAnswer((_) async => true);

    await ReviewRepository(remote).deleteDraft('r1');

    verify(delete).called(1);
  });

  test('throws when nothing was deleted, e.g. the review was approved meanwhile', () async {
    when(delete).thenAnswer((_) async => false);

    await expectLater(ReviewRepository(remote).deleteDraft('r1'), throwsStateError);
  });
}
