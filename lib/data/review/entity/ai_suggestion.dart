import 'review_pack.dart';

/// One answer from Claude, kept with the review so usage and cost can be reported.
class AiSuggestion {
  const AiSuggestion({
    required this.ticketThemes,
    required this.watchOut,
    required this.agenda,
    required this.model,
    required this.inputTokens,
    required this.outputTokens,
    required this.costUsd,
    required this.requestedAt,
  });

  factory AiSuggestion.fromJson(Map<String, dynamic> json) {
    List<String> strings(String key) => [for (final s in json[key] as List<dynamic>? ?? []) '$s'];
    return AiSuggestion(
      ticketThemes: strings('ticketThemes'),
      watchOut: stringList(json['watchOut']),
      agenda: strings('agenda'),
      model: json['model'] as String? ?? '',
      inputTokens: (json['inputTokens'] as num?)?.toInt() ?? 0,
      outputTokens: (json['outputTokens'] as num?)?.toInt() ?? 0,
      costUsd: (json['costUsd'] as num?)?.toDouble(),
      requestedAt: DateTime.tryParse(json['requestedAt'] as String? ?? '') ?? DateTime(1970),
    );
  }

  final List<String> ticketThemes;
  final List<String> watchOut;
  final List<String> agenda;
  final String model;
  final int inputTokens;
  final int outputTokens;

  /// Null when the price of the serving model is unknown.
  final double? costUsd;
  final DateTime requestedAt;

  Map<String, dynamic> toJson() => {
    'ticketThemes': ticketThemes,
    'watchOut': watchOut,
    'agenda': agenda,
    'model': model,
    'inputTokens': inputTokens,
    'outputTokens': outputTokens,
    'costUsd': costUsd,
    'requestedAt': requestedAt.toIso8601String(),
  };
}
