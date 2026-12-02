import 'row_reader.dart';

class Ticket {
  const Ticket({
    required this.id,
    required this.createdAt,
    required this.customerId,
    required this.requesterName,
    required this.requesterEmail,
    required this.channel,
    required this.subject,
    required this.body,
    required this.category,
    required this.priority,
    required this.firstResponseAt,
    required this.status,
    required this.resolvedAt,
    required this.csatRating,
  });

  factory Ticket.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return Ticket(
      id: r.str('ticket_id'),
      createdAt: r.date('created_at'),
      customerId: r.str('customer_id'),
      requesterName: r.raw('requester_name'),
      requesterEmail: r.raw('requester_email'),
      channel: r.raw('channel'),
      subject: r.raw('subject'),
      body: r.raw('body'),
      category: r.raw('category'),
      priority: r.raw('priority'),
      firstResponseAt: r.dateOrNull('first_response_at'),
      status: r.raw('status'),
      resolvedAt: r.dateOrNull('resolved_at'),
      csatRating: r.integerOrNull('csat_rating'),
    );
  }

  final String id;

  /// Wall-clock US Central.
  final DateTime createdAt;
  final String customerId;
  final String requesterName;
  final String requesterEmail;
  final String channel;
  final String subject;
  final String body;

  /// As tagged by the agent; empty on about a quarter of tickets and sometimes wrong.
  final String category;
  final String priority;
  final DateTime? firstResponseAt;

  /// solved / pending / open. Pending is assumed to mean waiting on the customer (Zendesk).
  final String status;
  final DateTime? resolvedAt;
  final int? csatRating;

  bool get isUnresolved => status != 'solved' && status != 'closed';
}
