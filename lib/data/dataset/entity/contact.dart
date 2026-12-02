import 'row_reader.dart';

class Contact {
  const Contact({
    required this.id,
    required this.customerId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    required this.status,
  });

  factory Contact.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return Contact(
      id: r.str('contact_id'),
      customerId: r.str('customer_id'),
      firstName: r.raw('first_name'),
      lastName: r.raw('last_name'),
      email: r.raw('email'),
      role: r.raw('role'),
      status: r.raw('status'),
    );
  }

  final String id;
  final String customerId;
  final String firstName;
  final String lastName;
  final String email;
  final String role;

  /// `active`, or `left the firm; still on invoice emails`.
  final String status;

  String get fullName => '$firstName $lastName'.trim();

  bool get isActive => status == 'active';

  bool get isExecutiveSponsor => role == 'Executive sponsor';
}
