import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../data/remote/supabase_data_source.dart';
import '../../../data/review/entity/business_review.dart';
import '../../../data/review/entity/review_pack.dart';
import 'review_content.dart';

abstract class IDeckBuilder {
  /// The editable customer deck (.pptx).
  Future<Uint8List> build({
    required ReviewPack pack,
    required Map<String, ItemDecision> decisions,
    required String accountManager,
    required DateTime approvedAt,
  });
}

@Singleton(as: IDeckBuilder)
class DeckBuilder implements IDeckBuilder {
  DeckBuilder(this._remote);

  final SupabaseDataSource _remote;

  @override
  Future<Uint8List> build({
    required ReviewPack pack,
    required Map<String, ItemDecision> decisions,
    required String accountManager,
    required DateTime approvedAt,
  }) => _remote.invokeForBytes(
    'build-deck',
    customerDeck(pack: pack, decisions: decisions, preparedBy: accountManager, date: approvedAt),
  );
}
