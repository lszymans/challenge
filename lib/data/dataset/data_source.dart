/// The CSV exports CS-4 needs. Uploaded files are identified by their header columns, not their
/// file names, because export file names are not reliable.
enum DataSource {
  customers(
    fileName: 'customers.csv',
    columns: {
      'customer_id',
      'name',
      'industry',
      'country',
      'employees',
      'plan',
      'status',
      'signup_date',
      'churn_date',
      'billing_frequency',
      'payment_method',
      'current_seats',
      'current_arr',
      'renewal_date',
      'account_manager',
      'accounting_integration',
    },
    dateColumns: ['signup_date', 'churn_date'],
  ),
  contacts(
    fileName: 'contacts.csv',
    columns: {'contact_id', 'customer_id', 'first_name', 'last_name', 'email', 'role', 'status'},
    dateColumns: [],
  ),
  contracts(
    fileName: 'contracts.csv',
    columns: {
      'customer_id',
      'term_start',
      'term_end',
      'plan',
      'seats',
      'price_per_seat_per_month',
      'platform_fee',
      'arr',
      'change_type',
      'prior_arr',
    },
    dateColumns: ['term_start'],
  ),
  usage(
    fileName: 'usage_monthly.csv',
    columns: {
      'month',
      'customer_id',
      'seats_licensed',
      'active_users',
      'logins',
      'invoices_sent',
      'payments_collected_usd',
      'uses_retainers',
      'uses_milestones',
      'uses_client_portal',
      'accounting_integration',
    },
    dateColumns: ['month'],
  ),
  tickets(
    fileName: 'tickets.csv',
    columns: {
      'ticket_id',
      'created_at',
      'customer_id',
      'requester_name',
      'requester_email',
      'channel',
      'subject',
      'body',
      'category',
      'priority',
      'first_response_at',
      'status',
      'resolved_at',
      'csat_rating',
    },
    dateColumns: ['created_at', 'first_response_at', 'resolved_at'],
  ),
  nps(
    fileName: 'nps_responses.csv',
    columns: {'response_id', 'survey', 'responded_on', 'customer_id', 'respondent_email', 'score'},
    dateColumns: ['responded_on'],
  ),
  invoices(
    fileName: 'invoices.csv',
    columns: {
      'invoice_id',
      'customer_id',
      'type',
      'issue_date',
      'due_date',
      'amount',
      'status',
      'paid_date',
      'payment_method',
    },
    dateColumns: ['issue_date', 'paid_date'],
  ),
  payments(
    fileName: 'payments.csv',
    columns: {
      'payment_id',
      'received_date',
      'amount',
      'method',
      'payer_name',
      'memo',
      'applied_date',
      'invoice_id',
    },
    dateColumns: ['received_date', 'applied_date'],
  ),
  arAging(
    fileName: 'ar_aging.csv',
    columns: {
      'invoice_id',
      'customer_id',
      'issue_date',
      'due_date',
      'amount',
      'days_past_due',
      'bucket',
      'status',
    },
    dateColumns: ['issue_date'],
  );

  const DataSource({required this.fileName, required this.columns, required this.dateColumns});

  /// Canonical file name used for the stored snapshot.
  final String fileName;
  final Set<String> columns;

  /// Event dates used to find the latest date in the file ("data as of"). Forward-looking dates
  /// (due, renewal, term end) are deliberately excluded: they fall after the export date.
  final List<String> dateColumns;

  static DataSource? byName(String name) {
    for (final source in values) {
      if (source.name == name) return source;
    }
    return null;
  }

  /// Picks the source whose required columns are all present. When several match, the one with
  /// the most required columns wins (customers.csv also has `customer_id` and `name`).
  static DataSource? detect(Iterable<String> headers) {
    final headerSet = headers.map((h) => h.trim()).toSet();
    DataSource? best;
    for (final source in values) {
      if (!headerSet.containsAll(source.columns)) continue;
      if (best == null || source.columns.length > best.columns.length) best = source;
    }
    return best;
  }

  /// The source sharing most columns with [headers], to explain a failed detection.
  static ({DataSource source, Set<String> missing})? closest(Iterable<String> headers) {
    final headerSet = headers.map((h) => h.trim()).toSet();
    ({DataSource source, Set<String> missing})? best;
    var bestScore = 0;
    for (final source in values) {
      final score = source.columns.intersection(headerSet).length;
      if (score > bestScore) {
        bestScore = score;
        best = (source: source, missing: source.columns.difference(headerSet));
      }
    }
    return best;
  }
}
