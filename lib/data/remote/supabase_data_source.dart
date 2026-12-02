import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Thin wrapper over the Supabase client so repositories can be unit-tested with mocks.
@singleton
class SupabaseDataSource {
  SupabaseDataSource(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>> insert(String table, Map<String, dynamic> values) {
    return _client.from(table).insert(values).select().single();
  }

  Future<Map<String, dynamic>> update(String table, String id, Map<String, dynamic> values) {
    return _client.from(table).update(values).eq('id', id).select().single();
  }

  Future<void> delete(String table, String id) => _client.from(table).delete().eq('id', id);

  /// Deletes the row only while [column] equals [value]. Returns false if nothing matched.
  Future<bool> deleteWhere(
    String table,
    String id, {
    required String column,
    required Object value,
  }) async {
    final rows = await _client.from(table).delete().eq('id', id).eq(column, value).select();
    return rows.isNotEmpty;
  }

  /// Rows where [column] equals [value] (all rows when [column] is null), newest first.
  Future<List<Map<String, dynamic>>> select(
    String table, {
    String? column,
    Object? value,
    required String orderBy,
    int? limit,
  }) {
    final filtered = column == null
        ? _client.from(table).select()
        : _client.from(table).select().eq(column, value!);
    final ordered = filtered.order(orderBy, ascending: false);
    return limit == null ? ordered : ordered.limit(limit);
  }

  Future<void> uploadFile(String bucket, String path, Uint8List bytes, String contentType) {
    return _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
  }

  /// Calls an Edge Function that answers with a binary file.
  Future<Uint8List> invokeForBytes(String function, Map<String, dynamic> body) async {
    final response = await _client.functions.invoke(function, body: body);
    final data = response.data;
    if (data is! Uint8List) throw StateError('$function did not return a file.');
    return data;
  }

  /// Calls an Edge Function that answers with a JSON object.
  Future<Map<String, dynamic>> invokeForJson(String function, Map<String, dynamic> body) async {
    final response = await _client.functions.invoke(function, body: body);
    return response.data as Map<String, dynamic>;
  }

  Future<Uint8List> downloadFile(String bucket, String path) =>
      _client.storage.from(bucket).download(path);

  Future<void> removeFiles(String bucket, List<String> paths) =>
      _client.storage.from(bucket).remove(paths);
}
