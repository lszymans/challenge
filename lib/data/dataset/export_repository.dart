import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../remote/supabase_data_source.dart';
import 'data_source.dart';
import 'dataset_parser.dart';
import 'entity/data_export.dart';
import 'entity/dataset.dart';
import 'entity/source_report.dart';

/// A file picked for upload, already recognised as one of the CS-4 sources.
class ExportFile {
  const ExportFile({required this.source, required this.text, required this.report});

  final DataSource source;
  final String text;
  final SourceReport report;
}

class LoadedExport {
  const LoadedExport({required this.export, required this.dataset});

  final DataExport export;
  final Dataset dataset;
}

abstract class IExportRepository {
  /// Stores the CSV snapshots in Storage and records the export. Returns the new export.
  Future<DataExport> upload({
    required List<ExportFile> files,
    required DateTime exportDate,
    required String uploadedBy,
  });

  /// The latest export with its parsed dataset, or null if nothing was imported yet. Cached for
  /// the session; [refresh] forces a reload.
  Future<LoadedExport?> loadLatest({bool refresh = false});

  /// Forgets the cached dataset, e.g. on sign out.
  void clearCache();
}

@Singleton(as: IExportRepository)
class ExportRepository implements IExportRepository {
  ExportRepository(this._remote);

  static const table = 'data_exports';
  static const bucket = 'exports';

  final SupabaseDataSource _remote;
  Future<LoadedExport?>? _cache;

  @override
  Future<DataExport> upload({
    required List<ExportFile> files,
    required DateTime exportDate,
    required String uploadedBy,
  }) async {
    final complete = DataSource.values.every((s) => files.any((f) => f.source == s));
    final row = await _remote.insert(table, {
      'export_date': exportDate.toIso8601String().substring(0, 10),
      'uploaded_by': uploadedBy,
      'sources': {for (final f in files) f.source.name: f.report.toJson()},
      'status': complete ? 'complete' : 'partial',
    });
    final export = DataExport.fromJson(row);

    try {
      for (final file in files) {
        await _remote.uploadFile(
          bucket,
          DataExport.storagePath(export.id, file.source),
          Uint8List.fromList(utf8.encode(file.text)),
          'text/csv',
        );
      }
    } catch (_) {
      // Without its files the export row would point at nothing; remove it so it is never used.
      await _remote.delete(table, export.id);
      rethrow;
    }

    _cache = null;
    return export;
  }

  @override
  void clearCache() => _cache = null;

  @override
  Future<LoadedExport?> loadLatest({bool refresh = false}) {
    final cached = _cache;
    if (!refresh && cached != null) return cached;

    final future = _fetchLatest();
    _cache = future;
    // A failed load must not stay cached, so the next call retries.
    unawaited(
      future.then<void>(
        (_) {},
        onError: (Object _) {
          if (identical(_cache, future)) _cache = null;
        },
      ),
    );
    return future;
  }

  Future<LoadedExport?> _fetchLatest() async {
    final rows = await _remote.select(table, orderBy: 'uploaded_at', limit: 1);
    if (rows.isEmpty) return null;
    final export = DataExport.fromJson(rows.first);

    final texts = <DataSource, String>{};
    for (final source in export.sources.keys) {
      final bytes = await _remote.downloadFile(bucket, DataExport.storagePath(export.id, source));
      texts[source] = utf8.decode(bytes, allowMalformed: true);
    }
    final parsed = DatasetParser.parseAll(texts);
    return LoadedExport(export: export, dataset: parsed.dataset);
  }
}
