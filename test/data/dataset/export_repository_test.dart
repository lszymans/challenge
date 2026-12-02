import 'dart:convert';

import 'package:challenge/data/dataset/data_source.dart';
import 'package:challenge/data/dataset/dataset_parser.dart';
import 'package:challenge/data/dataset/export_repository.dart';
import 'package:challenge/data/remote/supabase_data_source.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helper/fixtures.dart';

class _MockRemote extends Mock implements SupabaseDataSource {}

Map<String, dynamic> _row({required String status, required Map<String, dynamic> sources}) => {
  'id': 'exp-1',
  'export_date': '2026-10-31',
  'uploaded_by': 'Daniel Banerjee',
  'uploaded_at': '2026-11-02T09:00:00Z',
  'sources': sources,
  'status': status,
};

ExportFile _file(DataSource source) {
  final text = fixtureText(source);
  return ExportFile(
    source: source,
    text: text,
    report: DatasetParser.parseSource(source, source.fileName, text).report,
  );
}

void main() {
  late _MockRemote remote;
  late ExportRepository repository;

  setUpAll(() => registerFallbackValue(Uint8List(0)));

  setUp(() {
    remote = _MockRemote();
    repository = ExportRepository(remote);
  });

  test('upload records a complete export and stores each CSV under its id', () async {
    final files = DataSource.values.map(_file).toList();
    when(() => remote.insert(any(), any())).thenAnswer(
      (inv) async => _row(
        status: (inv.positionalArguments[1] as Map<String, dynamic>)['status'] as String,
        sources: const {},
      ),
    );
    when(() => remote.uploadFile(any(), any(), any(), any())).thenAnswer((_) async {});

    final export = await repository.upload(
      files: files,
      exportDate: DateTime(2026, 10, 31),
      uploadedBy: 'Daniel Banerjee',
    );

    expect(export.status.name, 'complete');
    final inserted =
        verify(() => remote.insert('data_exports', captureAny())).captured.single
            as Map<String, dynamic>;
    expect(inserted['export_date'], '2026-10-31');
    expect((inserted['sources'] as Map<String, dynamic>).keys, hasLength(9));
    final paths = verify(
      () => remote.uploadFile('exports', captureAny(), any(), 'text/csv'),
    ).captured;
    expect(paths, hasLength(9));
    expect(paths, contains('exp-1/customers.csv'));
  });

  test('a partial upload is marked partial', () async {
    when(() => remote.insert(any(), any())).thenAnswer(
      (inv) async => _row(
        status: (inv.positionalArguments[1] as Map<String, dynamic>)['status'] as String,
        sources: const {},
      ),
    );
    when(() => remote.uploadFile(any(), any(), any(), any())).thenAnswer((_) async {});

    final export = await repository.upload(
      files: [_file(DataSource.customers)],
      exportDate: DateTime(2026, 10, 31),
      uploadedBy: 'x',
    );

    expect(export.status.name, 'partial');
  });

  test('if a file upload fails, the export row is removed so it is never used', () async {
    when(
      () => remote.insert(any(), any()),
    ).thenAnswer((_) async => _row(status: 'complete', sources: const {}));
    when(() => remote.uploadFile(any(), any(), any(), any())).thenThrow(Exception('network'));
    when(() => remote.delete(any(), any())).thenAnswer((_) async {});

    await expectLater(
      repository.upload(
        files: [_file(DataSource.customers)],
        exportDate: DateTime(2026, 10, 31),
        uploadedBy: 'x',
      ),
      throwsException,
    );
    verify(() => remote.delete('data_exports', 'exp-1')).called(1);
  });

  test('loadLatest parses the stored CSVs and caches them for the session', () async {
    when(
      () => remote.select('data_exports', orderBy: 'uploaded_at', limit: 1),
    ).thenAnswer(
      (_) async => [
        _row(
          status: 'partial',
          sources: {
            'customers': {'file_name': 'customers.csv', 'row_count': 5},
          },
        ),
      ],
    );
    when(() => remote.downloadFile('exports', 'exp-1/customers.csv')).thenAnswer(
      (_) async => Uint8List.fromList(utf8.encode(fixtureText(DataSource.customers))),
    );

    final first = await repository.loadLatest();
    final second = await repository.loadLatest();

    expect(first!.dataset.customers, hasLength(5));
    expect(first.export.missingSources, hasLength(8));
    expect(identical(first, second), isTrue);
    verify(() => remote.downloadFile(any(), any())).called(1);
  });

  test('a failed load is not cached', () async {
    var calls = 0;
    when(
      () => remote.select('data_exports', orderBy: 'uploaded_at', limit: 1),
    ).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw Exception('offline');
      return [];
    });

    await expectLater(repository.loadLatest(), throwsException);
    expect(await repository.loadLatest(), isNull);
  });
}
