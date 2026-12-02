import 'ar_aging_row.dart';
import 'contact.dart';
import 'contract_term.dart';
import 'customer.dart';
import 'invoice.dart';
import 'nps_response.dart';
import 'payment.dart';
import 'ticket.dart';
import 'usage_month.dart';

/// All records of one export, indexed by customer.
class Dataset {
  Dataset({
    this.customers = const [],
    this.contacts = const [],
    this.contracts = const [],
    this.usage = const [],
    this.tickets = const [],
    this.nps = const [],
    this.invoices = const [],
    this.payments = const [],
    this.arAging = const [],
  }) : customersById = {for (final c in customers) c.id: c},
       _contacts = _group(contacts, (e) => e.customerId),
       _contracts = _group(contracts, (e) => e.customerId),
       _usage = _group(usage, (e) => e.customerId),
       _tickets = _group(tickets, (e) => e.customerId),
       _nps = _group(nps, (e) => e.customerId),
       _invoices = _group(invoices, (e) => e.customerId),
       _arAging = _group(arAging, (e) => e.customerId);

  final List<Customer> customers;
  final List<Contact> contacts;
  final List<ContractTerm> contracts;
  final List<UsageMonth> usage;
  final List<Ticket> tickets;
  final List<NpsResponse> nps;
  final List<Invoice> invoices;
  final List<Payment> payments;
  final List<ArAgingRow> arAging;

  final Map<String, Customer> customersById;
  final Map<String, List<Contact>> _contacts;
  final Map<String, List<ContractTerm>> _contracts;
  final Map<String, List<UsageMonth>> _usage;
  final Map<String, List<Ticket>> _tickets;
  final Map<String, List<NpsResponse>> _nps;
  final Map<String, List<Invoice>> _invoices;
  final Map<String, List<ArAgingRow>> _arAging;

  List<Contact> contactsOf(String customerId) => _contacts[customerId] ?? const [];

  /// Sorted by term start.
  List<ContractTerm> contractsOf(String customerId) =>
      [...?_contracts[customerId]]..sort((a, b) => a.termStart.compareTo(b.termStart));

  /// Sorted by month.
  List<UsageMonth> usageOf(String customerId) =>
      [...?_usage[customerId]]..sort((a, b) => a.month.compareTo(b.month));

  /// Sorted by creation time.
  List<Ticket> ticketsOf(String customerId) =>
      [...?_tickets[customerId]]..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  /// Sorted by response date.
  List<NpsResponse> npsOf(String customerId) =>
      [...?_nps[customerId]]..sort((a, b) => a.respondedOn.compareTo(b.respondedOn));

  /// Sorted by issue date.
  List<Invoice> invoicesOf(String customerId) =>
      [...?_invoices[customerId]]..sort((a, b) => a.issueDate.compareTo(b.issueDate));

  List<ArAgingRow> arAgingOf(String customerId) => _arAging[customerId] ?? const [];

  /// Receipts not matched to any invoice; matching them to a customer is a judgement call.
  List<Payment> get unappliedPayments => payments.where((p) => p.isUnapplied).toList();

  static Map<String, List<T>> _group<T>(List<T> items, String Function(T) key) {
    final map = <String, List<T>>{};
    for (final item in items) {
      (map[key(item)] ??= []).add(item);
    }
    return map;
  }
}
