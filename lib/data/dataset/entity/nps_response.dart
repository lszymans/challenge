import 'row_reader.dart';

class NpsResponse {
  const NpsResponse({
    required this.id,
    required this.survey,
    required this.respondedOn,
    required this.customerId,
    required this.respondentEmail,
    required this.score,
  });

  factory NpsResponse.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return NpsResponse(
      id: r.str('response_id'),
      survey: r.raw('survey'),
      respondedOn: r.date('responded_on'),
      customerId: r.str('customer_id'),
      respondentEmail: r.raw('respondent_email'),
      score: r.integer('score'),
    );
  }

  final String id;
  final String survey;
  final DateTime respondedOn;
  final String customerId;
  final String respondentEmail;
  final int score;
}
