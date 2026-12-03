import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../../../common/service/clock.dart';
import '../../../data/dataset/data_freshness.dart';
import '../../../data/dataset/data_source.dart';
import '../../../data/dataset/entity/contact.dart';
import '../../../data/dataset/entity/contract_term.dart';
import '../../../data/dataset/entity/customer.dart';
import '../../../data/dataset/entity/data_export.dart';
import '../../../data/dataset/entity/dataset.dart';
import '../../../data/dataset/entity/invoice.dart';
import '../../../data/dataset/entity/plan.dart';
import '../../../data/dataset/entity/ticket.dart';
import '../../../data/dataset/entity/usage_month.dart';
import '../../../data/review/entity/review_pack.dart';
import 'business_hours.dart';
import 'payment_matcher.dart';
import 'ticket_signals.dart';

/// Drafts a business review from one export with deterministic rules. Everything it states
/// carries the records behind it; billing and ticket-derived items always need the AM's check.
class ReviewGenerator {
  ReviewGenerator({required this.dataset, required this.export, required DateTime now})
    : _now = now,
      _today = dateOnly(now),
      _freshness = DataFreshness.of(export, now);

  final Dataset dataset;
  final DataExport export;
  final DateTime _now;
  final DateTime _today;
  final DataFreshness _freshness;

  static const utilisationChangePp = 10;
  static const highUtilisation = 0.9;
  static const renewalWindowDays = 90;
  static const slaFirstResponseHours = 1.0;

  static const _noteValueAssumption =
      "Assumption: invoices_sent and payments_collected_usd are the customer's own billing "
      'run through Ledgerline. The export does not define them.';
  static const _noteTimeToPayment =
      "Time to payment for the customer's own clients is not in the exports; only "
      "Ledgerline's own invoices to the customer are (see Billing).";
  static const _noteUtilisation =
      'Utilisation = active users ÷ licensed seats, as exported. The export does not define '
      '"active user".';
  static const _notePending =
      'Pending is read as "waiting on the customer"; open and pending both count as '
      'unresolved.';
  static const _noteWriteOffDate =
      'For written-off invoices the paid_date column is read as the write-off date: in the data '
      'room it is always 150 days after issue, matching the automatic card write-off rule. This '
      'is inferred, not documented.';
  static const _noteCashApplication =
      'Cash application lags 3-5 working days, so an invoice can show unpaid although the '
      'money arrived. Never present a balance as confirmed.';

  static final _usd = NumberFormat.currency(locale: 'en_US', symbol: r'$', decimalDigits: 0);
  static final _date = DateFormat('MMM d, yyyy', 'en_US');
  static final _monthYear = DateFormat('MMM yyyy', 'en_US');
  static final _pct = NumberFormat.percentPattern('en_US');

  ReviewPack generate(String customerId) {
    final customer = dataset.customersById[customerId];
    if (customer == null) {
      throw ArgumentError.value(customerId, 'customerId', 'not in the export');
    }
    final ctx = _Context(this, customer);

    final sections = [
      _snapshot(ctx),
      _valueDelivered(ctx),
      _usageAdoption(ctx),
      _support(ctx),
      _billing(ctx),
      _nps(ctx),
      _expansion(ctx),
    ];
    // Built last: they summarise what the other sections found.
    final winsConcerns = _winsConcerns(ctx);
    final dataIssues = _dataIssues(ctx);
    final agenda = _agenda(ctx);

    return ReviewPack(
      customerId: customer.id,
      customerName: customer.name,
      exportId: export.id,
      exportDate: export.exportDate,
      generatedAt: _now,
      sections: [sections[0], winsConcerns, _lastReview(), ...sections.skip(1), dataIssues, agenda],
      watchOut: _watchOut(ctx),
      sourceDates: [
        for (final source in DataSource.values)
          if (export.sources[source] case final report?)
            SourceDates(source: source, from: report.earliestDate, to: report.latestDate),
      ],
      usageSeries: [
        for (final u in ctx.usage)
          UsagePoint(
            month: u.month,
            utilisation: u.utilisation,
            logins: u.logins,
            invoicesSent: u.invoicesSent,
            paymentsCollected: u.paymentsCollectedUsd,
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------------------------
  // Sections
  // ---------------------------------------------------------------------------------------------

  ReviewSection _snapshot(_Context ctx) {
    final c = ctx.customer;
    final items = <ReviewItem>[
      ReviewItem(
        id: 'snapshot.plan',
        text: '${c.planLabel} plan, ${c.currentSeats} seats, ${c.billingFrequency} billing.',
        audience: Audience.customerDefault,
        tone: ItemTone.neutral,
        evidence: [_customerEvidence(c)],
      ),
      ReviewItem(
        id: 'snapshot.value',
        text: 'Annual contract value ${_usd.format(c.currentArr)}, paid by ${c.paymentMethod}.',
        tone: ItemTone.neutral,
        evidence: [_customerEvidence(c)],
      ),
      if (c.signupDate != null)
        ReviewItem(
          id: 'snapshot.since',
          text:
              'Customer since ${_date.format(c.signupDate!)}'
              '${c.accountingIntegration == 'none' ? '' : ', connected to ${c.accountingIntegration}'}.',
          audience: Audience.customerDefault,
          tone: ItemTone.neutral,
          evidence: [_customerEvidence(c)],
        ),
      if (c.renewalDate != null)
        ReviewItem(
          id: 'snapshot.renewal',
          text: ctx.daysToRenewal! >= 0
              ? 'Current term renews on ${_date.format(c.renewalDate!)}.'
              : 'Renewal date ${_date.format(c.renewalDate!)} has passed; check the renewal '
                    'status in HubSpot.',
          tone: ItemTone.neutral,
          evidence: [_customerEvidence(c)],
          audience: ctx.daysToRenewal! >= 0 ? Audience.customerDefault : Audience.internalOnly,
        ),
      if (ctx.contracts.isNotEmpty)
        ReviewItem(
          id: 'snapshot.contracts',
          text:
              'Contract history: ${ctx.contracts.map((t) => '${t.termStart.year} '
                  '${t.changeType} ${t.planLabel} ${t.seats} seats ${_usd.format(t.arr)}').join(' → ')}.',
          tone: ItemTone.neutral,
          evidence: [
            for (final t in ctx.contracts)
              EvidenceRef(
                source: DataSource.contracts,
                recordId: '${t.customerId} ${_isoDate(t.termStart)}',
                summary:
                    '${t.changeType}: ${t.seats} seats × \$${t.pricePerSeatMonth.round()}'
                    ' + fee ${_usd.format(t.platformFee)} = ${_usd.format(t.arr)}',
              ),
          ],
        ),
      if (ctx.activeContacts.isNotEmpty)
        ReviewItem(
          id: 'snapshot.contacts',
          text:
              'Suggested attendees: ${ctx.activeContacts.map((p) => '${p.fullName} '
                  '(${p.role})').join('; ')}.',
          tone: ItemTone.neutral,
          evidence: [for (final p in ctx.activeContacts) _contactEvidence(p)],
        )
      else
        const ReviewItem(
          id: 'snapshot.noContacts',
          text: 'No active contacts on record. Find the right attendees before sending anything.',
          tone: ItemTone.caution,
          requiresExplicitApproval: true,
        ),
      // Only Enterprise has a named AM and sponsor; most smaller accounts list none.
      if (c.plan == Plan.enterprise && !ctx.contacts.any((p) => p.isActive && p.isExecutiveSponsor))
        const ReviewItem(
          id: 'snapshot.noSponsor',
          text: 'No active executive sponsor on record.',
          tone: ItemTone.concern,
        ),
      for (final p in ctx.contacts.where((p) => !p.isActive))
        ReviewItem(
          id: 'snapshot.left.${p.id}',
          text:
              '${p.fullName} (${p.role}) has left the firm but is still on invoice emails. '
              'Do not send the review pack to them.',
          tone: ItemTone.caution,
          evidence: [_contactEvidence(p)],
          requiresExplicitApproval: true,
        ),
    ];
    return ReviewSection(
      kind: ReviewSectionKind.snapshot,
      items: items,
      unavailableSources: _missing([DataSource.contracts, DataSource.contacts]),
    );
  }

  /// No export holds goals or actions from earlier reviews: they live in HubSpot notes, Gong
  /// and the AM's head, so the AM adds them to the slides.
  ReviewSection _lastReview() => const ReviewSection(
    kind: ReviewSectionKind.lastReview,
    items: [
      ReviewItem(
        id: 'lastReview.none',
        text:
            'None recorded. Goals and agreed actions from the last review are not in the data '
            'exports: check HubSpot notes and Gong, and add them to the slides if needed.',
        tone: ItemTone.neutral,
      ),
    ],
  );

  /// At most three reasons, most urgent first.
  String _watchOut(_Context ctx) {
    bool has(Set<SensitiveSignal> signals) =>
        ctx.sensitiveTickets.any((f) => f.signals.any(signals.contains));
    final nps = dataset.npsOf(ctx.customer.id);
    final change = ctx.utilisationChangePp;
    final days = ctx.daysToRenewal;
    final reasons = [
      if (has({SensitiveSignal.cancellation, SensitiveSignal.legal, SensitiveSignal.dataExposure}))
        'a ticket mentions cancellation, legal action or data exposure',
      if (has({SensitiveSignal.ownershipChange})) 'a ticket mentions an ownership change',
      if (ctx.invoices.any((i) => i.isUnpaid && ctx.isPastDue(i)))
        'invoice overdue per records (confirm with Finance)',
      if (nps.isNotEmpty && nps.last.score <= 6) 'latest NPS ${nps.last.score}',
      if (change != null && change <= -utilisationChangePp)
        'seat utilisation down ${change.abs().round()} points',
      if (days != null && days >= 0 && days <= renewalWindowDays) 'renewal in $days days',
    ].take(3);
    if (reasons.isEmpty) return 'Nothing flagged in the data.';
    return 'Watch out for: ${reasons.join('; ')}.';
  }

  ReviewSection _valueDelivered(_Context ctx) {
    final last12 = ctx.lastMonths(12);
    final items = <ReviewItem>[];
    if (last12.isNotEmpty) {
      final invoices = last12.fold<int>(0, (sum, u) => sum + u.invoicesSent);
      final collected = last12.fold<double>(0, (sum, u) => sum + u.paymentsCollectedUsd);
      items.add(
        ReviewItem(
          id: 'value.last12',
          text:
              'From ${_monthYear.format(last12.first.month)} to '
              '${_monthYear.format(last12.last.month)} your team sent $invoices invoices and '
              'collected ${_usd.format(collected)} through Ledgerline.',
          audience: Audience.customerDefault,
          tone: ItemTone.win,
          evidence: [_usageEvidence(last12.first), _usageEvidence(last12.last)],
        ),
      );

      final recent = ctx.lastMonths(6);
      final prior = ctx.monthsBefore(6, 6);
      if (prior.length == 6) {
        final recentSum = recent.fold<double>(0, (s, u) => s + u.paymentsCollectedUsd);
        final priorSum = prior.fold<double>(0, (s, u) => s + u.paymentsCollectedUsd);
        if (priorSum > 0) {
          final change = (recentSum - priorSum) / priorSum;
          items.add(
            ReviewItem(
              id: 'value.trend',
              text:
                  'Payments collected in the last 6 months: ${_usd.format(recentSum)}, '
                  '${change >= 0 ? 'up' : 'down'} ${_pct.format(change.abs())} on the 6 months '
                  'before (${_usd.format(priorSum)}).',
              tone: change >= 0.1
                  ? ItemTone.win
                  : (change <= -0.1 ? ItemTone.concern : ItemTone.neutral),
              evidence: [_usageEvidence(prior.first), _usageEvidence(recent.last)],
              audience: change > -0.1 ? Audience.customerDefault : Audience.internalOnly,
            ),
          );
        }
      }
    }
    return ReviewSection(
      kind: ReviewSectionKind.valueDelivered,
      items: items,
      unavailableSources: _missing([DataSource.usage]),
      notes: const [
        _noteValueAssumption,
        _noteTimeToPayment,
      ],
    );
  }

  ReviewSection _usageAdoption(_Context ctx) {
    final items = <ReviewItem>[];
    final latest = ctx.usage.isEmpty ? null : ctx.usage.last;
    if (latest != null) {
      items.add(
        ReviewItem(
          id: 'usage.latest',
          text:
              'In ${_monthYear.format(latest.month)}, ${latest.activeUsers} of '
              '${latest.seatsLicensed} licensed seats were active '
              '(${_pct.format(latest.utilisation)}), with ${latest.logins} logins.',
          audience: Audience.customerDefault,
          tone: ItemTone.neutral,
          evidence: [_usageEvidence(latest)],
        ),
      );

      final change = ctx.utilisationChangePp;
      if (change != null) {
        final recent = ctx.avgUtilisation(ctx.lastMonths(6));
        final prior = ctx.avgUtilisation(ctx.monthsBefore(6, 6));
        final tone = change >= utilisationChangePp
            ? ItemTone.win
            : (change <= -utilisationChangePp ? ItemTone.concern : ItemTone.neutral);
        items.add(
          ReviewItem(
            id: 'usage.trend',
            text:
                'Average seat utilisation over the last 6 months was ${_pct.format(recent)}, '
                '${switch (tone) {
                  ItemTone.win => 'up',
                  ItemTone.concern => 'down',
                  _ => 'about level',
                }} from ${_pct.format(prior)} in the 6 months before.',
            tone: tone,
            evidence: [_usageEvidence(ctx.monthsBefore(6, 6).first), _usageEvidence(latest)],
            audience: tone == ItemTone.concern ? Audience.internalOnly : Audience.customerDefault,
          ),
        );
      }

      final used = [
        if (latest.usesRetainers) 'retainers',
        if (latest.usesMilestones) 'milestone billing',
        if (latest.usesClientPortal) 'the client portal',
        if (latest.accountingIntegration != 'none') 'the ${latest.accountingIntegration} sync',
      ];
      if (used.isNotEmpty) {
        items.add(
          ReviewItem(
            id: 'usage.features',
            text: 'Features in use: ${used.join(', ')}.',
            audience: Audience.customerDefault,
            tone: ItemTone.win,
            evidence: [_usageEvidence(latest)],
          ),
        );
      }
    }
    final plan = ctx.customer.plan;
    if (latest != null && plan != null) {
      final plays = [
        if (plan.includesRetainers && !latest.usesRetainers) 'retainers',
        if (plan.includesMilestones && !latest.usesMilestones) 'milestone billing',
        if (!latest.usesClientPortal) 'the client portal',
        if (latest.accountingIntegration == 'none') 'a QuickBooks Online or Xero integration',
      ];
      if (plays.isNotEmpty) {
        items.add(
          ReviewItem(
            id: 'usage.unused',
            text:
                'Included in your plan but not yet in use: ${plays.join(', ')}. We can help you '
                'set these up.',
            audience: Audience.customerDefault,
            tone: ItemTone.neutral,
            evidence: [_usageEvidence(latest)],
          ),
        );
      }
    }
    return ReviewSection(
      kind: ReviewSectionKind.usageAdoption,
      items: items,
      unavailableSources: _missing([DataSource.usage]),
      notes: const [
        _noteUtilisation,
      ],
    );
  }

  ReviewSection _support(_Context ctx) {
    final tickets = ctx.tickets;
    final items = <ReviewItem>[];
    final range = _ticketRange();

    if (tickets.isEmpty) {
      items.add(
        ReviewItem(
          id: 'support.none',
          text: 'No support tickets${range == null ? '' : ' between $range'}.',
          audience: Audience.customerDefault,
          tone: ItemTone.neutral,
        ),
      );
    } else {
      final responseHours = [
        for (final t in tickets)
          if (t.firstResponseAt != null) businessHoursBetween(t.createdAt, t.firstResponseAt!),
      ]..sort();
      final median = responseHours.isEmpty ? null : responseHours[responseHours.length ~/ 2];
      items.add(
        ReviewItem(
          id: 'support.summary',
          text:
              'We handled ${tickets.length} support requests'
              '${range == null ? '' : ' between $range'}.',
          audience: Audience.customerDefault,
          tone: ItemTone.neutral,
          evidence: [for (final t in tickets) _ticketEvidence(t)],
        ),
      );
      if (median != null) {
        items.add(
          ReviewItem(
            id: 'support.response',
            text: 'Median first response: ${median.toStringAsFixed(1)} business hours.',
            // The AM decides whether to show response times when we missed the commitment.
            audience: _missedSla(ctx).isEmpty
                ? Audience.customerDefault
                : Audience.customerOptional,
            tone: ItemTone.neutral,
            evidence: [for (final t in tickets) _ticketEvidence(t)],
          ),
        );
      }

      final byCategory = <String, int>{};
      for (final t in tickets) {
        final key = t.category.isEmpty ? 'uncategorised' : t.category;
        byCategory[key] = (byCategory[key] ?? 0) + 1;
      }
      final csat = [for (final t in tickets) ?t.csatRating];
      items.add(
        ReviewItem(
          id: 'support.categories',
          text:
              'By category (as tagged by agents): '
              '${byCategory.entries.map((e) => '${e.value} ${e.key}').join(', ')}. '
              '${csat.isEmpty ? 'No CSAT ratings.' : 'CSAT ${csat.join(', ')} '
                        '(${csat.length} of ${tickets.length} rated).'}',
          tone: ItemTone.neutral,
          evidence: [for (final t in tickets) _ticketEvidence(t)],
        ),
      );

      final missed = _missedSla(ctx);
      if (missed.isNotEmpty) {
        items.add(
          ReviewItem(
            id: 'support.sla',
            text:
                'First response took longer than the 1 business hour Enterprise commitment '
                'on ${missed.length} of ${tickets.length} tickets (approximate).',
            tone: ItemTone.concern,
            evidence: [for (final t in missed) _ticketEvidence(t)],
          ),
        );
      }

      for (final t in tickets.where((t) => t.isUnresolved)) {
        items.add(
          ReviewItem(
            id: 'support.open.${t.id}',
            text:
                '${_freshness.isStale ? 'STALE: ' : ''}Unresolved ticket ${t.id} '
                '(${t.status}, opened ${_date.format(t.createdAt)}): "${_excerpt(t.body)}"',
            tone: ItemTone.concern,
            evidence: [_ticketEvidence(t)],
          ),
        );
      }

      for (final finding in ctx.sensitiveTickets) {
        final t = finding.ticket;
        final hints = [
          if (t.category.isEmpty) 'untagged',
          for (final s in finding.signals)
            if (t.category.isNotEmpty &&
                s.expectedCategory != null &&
                t.category != s.expectedCategory)
              'tagged "${t.category}", possibly mis-tagged',
          if (!t.isUnresolved) 'marked ${t.status}',
        ];
        items.add(
          ReviewItem(
            id: 'support.sensitive.${t.id}',
            text:
                'Ticket ${t.id} (${_date.format(t.createdAt)}'
                '${hints.isEmpty ? '' : '; ${hints.toSet().join('; ')}'}) mentions '
                '${finding.signals.map((s) => s.label).join(' and ')}: "${_excerpt(t.body)}" '
                'Ticket text is unverified: confirm before the review.',
            tone: ItemTone.caution,
            evidence: [_ticketEvidence(t)],
            requiresExplicitApproval: true,
          ),
        );
      }
    }

    return ReviewSection(
      kind: ReviewSectionKind.support,
      items: items,
      isStale: _freshness.isStale,
      unavailableSources: _missing([DataSource.tickets]),
      notes: [
        'Ticket history in the export covers ${range ?? 'an unknown period'} only.',
        'Business hours: Mon-Fri 8:00-18:00 US Central, no holiday calendar.',
        _notePending,
        if (ctx.requestersNotInContacts > 0)
          '${ctx.requestersNotInContacts} of ${tickets.length} ticket requesters are not in the contacts list.',
      ],
    );
  }

  /// Enterprise tickets answered later than the contractual first response (approximate).
  List<Ticket> _missedSla(_Context ctx) => [
    if (ctx.customer.plan == Plan.enterprise)
      for (final t in ctx.tickets)
        if (t.firstResponseAt != null &&
            businessHoursBetween(t.createdAt, t.firstResponseAt!) > slaFirstResponseHours)
          t,
  ];

  ReviewSection _billing(_Context ctx) {
    final items = <ReviewItem>[];
    final asOf = _date.format(export.exportDate);
    final unpaid = ctx.invoices.where((i) => i.isUnpaid).toList();
    final matches = PaymentMatcher.match(
      customer: ctx.customer,
      unpaidInvoices: unpaid,
      unappliedPayments: dataset.unappliedPayments,
    );
    final stalePrefix = _freshness.isStale ? 'STALE: ' : '';

    for (final invoice in unpaid.where((i) => ctx.isPastDue(i))) {
      final aging = dataset.arAgingOf(ctx.customer.id).where((a) => a.invoiceId == invoice.id);
      final related = matches.where((m) => m.invoice?.id == invoice.id).toList();
      items.add(
        ReviewItem(
          id: 'billing.pastDue.${invoice.id}',
          text:
              '${stalePrefix}Overdue per records as of $asOf; confirm with Finance before '
              'raising. ${invoice.id}: ${_usd.format(invoice.amount)}, issued '
              '${_date.format(invoice.issueDate)}, due '
              '${invoice.dueDate == null ? 'n/a' : _date.format(invoice.dueDate!)}, ledger status '
              '"${invoice.status}"'
              '${aging.isEmpty ? '' : ', ${aging.first.daysPastDue} days past due'}.'
              '${related.isEmpty ? '' : ' A matching unapplied payment exists (below): it may '
                        'already be paid.'}',
          tone: ItemTone.caution,
          evidence: [
            _invoiceEvidence(invoice),
            for (final a in aging)
              EvidenceRef(
                source: DataSource.arAging,
                recordId: a.invoiceId,
                summary: '${a.bucket}, ${a.daysPastDue} days past due, status ${a.status}',
              ),
            for (final m in related) _paymentEvidence(m),
          ],
          requiresExplicitApproval: true,
        ),
      );
    }

    for (final m in matches) {
      final p = m.payment;
      items.add(
        ReviewItem(
          id: 'billing.unapplied.${p.id}',
          text:
              'Possible payment not yet applied in the ledger: ${p.id}, '
              '${_usd.format(p.amount)} received ${_date.format(p.receivedDate)} from '
              '"${p.payerName}"${p.memo.isEmpty ? '' : ' (memo "${p.memo}")'}, '
              '${switch (m.reason) {
                MatchReason.memoInvoiceNumber => 'memo names ${m.invoice!.id}',
                MatchReason.nameAndAmount => 'same payer name and amount as ${m.invoice!.id}',
                MatchReason.nameOnly => 'same payer name, amount matches no open invoice',
              }}. Confirm with Finance.',
          tone: ItemTone.caution,
          evidence: [_paymentEvidence(m), if (m.invoice != null) _invoiceEvidence(m.invoice!)],
          requiresExplicitApproval: true,
        ),
      );
    }

    final notYetDue = unpaid.where((i) => !ctx.isPastDue(i)).toList();
    for (final invoice in notYetDue) {
      items.add(
        ReviewItem(
          id: 'billing.open.${invoice.id}',
          text:
              '${stalePrefix}Open, not yet due per records as of $asOf: ${invoice.id}, '
              '${_usd.format(invoice.amount)}, due '
              '${invoice.dueDate == null ? 'n/a' : _date.format(invoice.dueDate!)}.',
          tone: ItemTone.neutral,
          evidence: [_invoiceEvidence(invoice)],
        ),
      );
    }

    if (unpaid.isEmpty) {
      items.add(
        ReviewItem(
          id: 'billing.clear',
          text: '${stalePrefix}No unpaid invoices per records as of $asOf.',
          tone: ItemTone.neutral,
        ),
      );
    }

    for (final i in ctx.invoices.where((i) => i.status == 'written_off')) {
      items.add(
        ReviewItem(
          id: 'billing.writtenOff.${i.id}',
          text:
              '${i.id} (${_usd.format(i.amount)}, ${i.paymentMethod}, issued '
              '${_date.format(i.issueDate)}) was written off'
              '${i.paidDate == null ? '' : ' on ${_date.format(i.paidDate!)}'}.',
          tone: ItemTone.concern,
          evidence: [_invoiceEvidence(i)],
        ),
      );
    }

    final yearAgo = DateTime(_today.year - 1, _today.month, _today.day);
    final paid = ctx.invoices
        .where((i) => i.paidDate != null && i.status == 'paid' && i.issueDate.isAfter(yearAgo))
        .toList();
    if (paid.isNotEmpty) {
      final days = paid.map((i) => i.paidDate!.difference(i.issueDate).inDays).toList();
      final late = paid.where((i) => i.dueDate != null && i.paidDate!.isAfter(i.dueDate!)).length;
      items.add(
        ReviewItem(
          id: 'billing.history',
          text:
              'Last 12 months: ${paid.length} Ledgerline invoices paid, on average '
              '${(days.reduce((a, b) => a + b) / days.length).round()} days after issue '
              '($late paid after the due date).',
          tone: late == 0 ? ItemTone.neutral : ItemTone.concern,
          evidence: [for (final i in paid) _invoiceEvidence(i)],
        ),
      );
    }

    return ReviewSection(
      kind: ReviewSectionKind.billing,
      items: items,
      isStale: _freshness.isStale,
      unavailableSources: _missing([DataSource.invoices, DataSource.payments, DataSource.arAging]),
      notes: const [
        _noteCashApplication,
        _noteWriteOffDate,
      ],
    );
  }

  ReviewSection _nps(_Context ctx) {
    final responses = dataset.npsOf(ctx.customer.id);
    final items = <ReviewItem>[];
    if (responses.isEmpty) {
      items.add(
        const ReviewItem(
          id: 'nps.none',
          text: 'No NPS responses on record for this account.',
          tone: ItemTone.neutral,
        ),
      );
    } else {
      final latest = responses.last;
      items.add(
        ReviewItem(
          id: 'nps.history',
          text:
              'NPS responses: ${responses.map((r) => '${r.score} '
                  '(${_monthYear.format(r.respondedOn)})').join(', ')}.',
          tone: latest.score >= 9
              ? ItemTone.win
              : (latest.score <= 6 ? ItemTone.concern : ItemTone.neutral),
          evidence: [
            for (final r in responses)
              EvidenceRef(
                source: DataSource.nps,
                recordId: r.id,
                summary: '${r.survey}: ${r.score} from ${r.respondentEmail}',
              ),
          ],
        ),
      );
    }
    return ReviewSection(
      kind: ReviewSectionKind.nps,
      items: items,
      unavailableSources: _missing([DataSource.nps]),
      notes: const ['Scores are per respondent; no account-level NPS is computed from so few.'],
    );
  }

  ReviewSection _expansion(_Context ctx) {
    final c = ctx.customer;
    final plan = c.plan;
    final items = <ReviewItem>[];
    final latest = ctx.usage.isEmpty ? null : ctx.usage.last;

    final recentUtil = ctx.avgUtilisation(ctx.lastMonths(3));
    if (latest != null && plan != null && recentUtil >= highUtilisation) {
      final extra = math.max(2, (c.currentSeats * 0.1).ceil());
      items.add(
        ReviewItem(
          id: 'expansion.seats',
          text:
              'Seat utilisation averaged ${_pct.format(recentUtil)} over the last 3 months. '
              'Propose $extra more seats at renewal: +'
              '${_usd.format(extra * plan.pricePerSeatMonth * 12)} ARR at list price '
              '(\$${plan.pricePerSeatMonth}/seat/month).',
          tone: ItemTone.win,
          evidence: [for (final u in ctx.lastMonths(3)) _usageEvidence(u)],
        ),
      );
    }

    for (final finding in ctx.expansionTickets) {
      final t = finding.ticket;
      for (final signal in finding.signals) {
        final included = signal.includedIn(plan);
        final next = plan?.next;
        final String text;
        if (included) {
          text =
              'Ticket ${t.id} asks about ${signal.label}, which the ${c.planLabel} plan '
              'already includes: offer enablement.';
        } else if (signal.minPlan != null && plan != null && next != null) {
          final seats = math.max(c.currentSeats, next.minSeats);
          final newArr = next.arrFor(seats);
          text =
              'Ticket ${t.id} asks about ${signal.label}, which needs the '
              '${signal.minPlan!.label} plan. ${next.label} at $seats seats: '
              '${_usd.format(newArr)} ARR at list price '
              '(${_usd.format(newArr - c.currentArr)} more than today).';
        } else {
          text =
              'Ticket ${t.id} mentions ${signal.label}: check whether they need more '
              'seats or a higher plan.';
        }
        items.add(
          ReviewItem(
            id: 'expansion.ticket.${t.id}.${signal.name}',
            text: '$text "${_excerpt(t.body)}"',
            tone: included ? ItemTone.neutral : ItemTone.win,
            evidence: [_ticketEvidence(t)],
          ),
        );
      }
    }

    if (items.isEmpty) {
      items.add(
        const ReviewItem(
          id: 'expansion.none',
          text: 'No expansion signal found in usage or tickets.',
          tone: ItemTone.neutral,
        ),
      );
    }
    return ReviewSection(
      kind: ReviewSectionKind.expansion,
      items: items,
      unavailableSources: _missing([DataSource.usage, DataSource.tickets]),
      notes: const ['Prices are list prices from the internal price list (2025).'],
    );
  }

  ReviewSection _winsConcerns(_Context ctx) {
    final c = ctx.customer;
    final items = <ReviewItem>[];
    final change = ctx.utilisationChangePp;
    if (change != null && change >= utilisationChangePp) {
      items.add(
        ReviewItem(
          id: 'wins.utilisation',
          text: 'Adoption grew: seat utilisation up ${change.round()} points over 6 months.',
          tone: ItemTone.win,
        ),
      );
    }
    final nps = dataset.npsOf(c.id);
    if (nps.isNotEmpty && nps.last.score >= 9) {
      items.add(
        ReviewItem(
          id: 'wins.nps',
          text: 'Latest NPS response is a ${nps.last.score}.',
          tone: ItemTone.win,
        ),
      );
    }

    if (change != null && change <= -utilisationChangePp) {
      items.add(
        ReviewItem(
          id: 'concerns.utilisation',
          text: 'Churn risk: seat utilisation down ${change.abs().round()} points over 6 months.',
          tone: ItemTone.concern,
        ),
      );
    }
    if (nps.isNotEmpty && nps.last.score <= 6) {
      items.add(
        ReviewItem(
          id: 'concerns.nps',
          text: 'Churn risk: latest NPS response is a ${nps.last.score} (detractor).',
          tone: ItemTone.concern,
        ),
      );
    }
    if (ctx.sensitiveTickets.isNotEmpty) {
      final labels = ctx.sensitiveTickets.expand((f) => f.signals).map((s) => s.label).toSet();
      items.add(
        ReviewItem(
          id: 'concerns.tickets',
          text:
              '${ctx.sensitiveTickets.length} ticket(s) mention ${labels.join(', ')}. '
              'Read them before the meeting (see Support).',
          tone: ItemTone.caution,
          evidence: [for (final f in ctx.sensitiveTickets) _ticketEvidence(f.ticket)],
          requiresExplicitApproval: true,
        ),
      );
    }
    final pastDue = ctx.invoices.where((i) => i.isUnpaid && ctx.isPastDue(i)).toList();
    if (pastDue.isNotEmpty) {
      items.add(
        ReviewItem(
          id: 'concerns.billing',
          text:
              '${pastDue.length} invoice(s) overdue per records as of '
              '${_date.format(export.exportDate)}; confirm with Finance before raising '
              '(see Billing).',
          tone: ItemTone.caution,
          evidence: [for (final i in pastDue) _invoiceEvidence(i)],
          requiresExplicitApproval: true,
        ),
      );
    }
    final days = ctx.daysToRenewal;
    if (days != null && days >= 0 && days <= renewalWindowDays) {
      items.add(
        ReviewItem(
          id: 'concerns.renewal',
          text:
              'Renewal in $days days (${_date.format(c.renewalDate!)}): prepare the renewal '
              'conversation (CS-2).',
          tone: ItemTone.concern,
        ),
      );
    }
    if (items.isEmpty) {
      items.add(
        const ReviewItem(
          id: 'wins.none',
          text: 'No notable wins or risks found in the data.',
          tone: ItemTone.neutral,
        ),
      );
    }
    return ReviewSection(kind: ReviewSectionKind.winsConcerns, items: items);
  }

  ReviewSection _dataIssues(_Context ctx) {
    final c = ctx.customer;
    final items = <ReviewItem>[];

    if (_freshness.isStale) {
      items.add(
        ReviewItem(
          id: 'data.stale',
          text:
              'The export is ${_freshness.ageDays} days old (as of '
              '${_date.format(export.exportDate)}). Billing and open tickets may be out of date.',
          tone: ItemTone.caution,
          requiresExplicitApproval: true,
        ),
      );
    }
    if (_freshness.missingSources.isNotEmpty) {
      items.add(
        ReviewItem(
          id: 'data.missingSources',
          text:
              'Not in this export: '
              '${_freshness.missingSources.map((s) => s.fileName).join(', ')}.',
          tone: ItemTone.caution,
          requiresExplicitApproval: true,
        ),
      );
    }

    final plan = c.plan;
    if (plan == null) {
      items.add(
        ReviewItem(
          id: 'data.unknownPlan',
          text: 'Plan "${c.planLabel}" is not on the price list.',
          tone: ItemTone.concern,
          evidence: [_customerEvidence(c)],
        ),
      );
    } else if (c.currentSeats < plan.minSeats) {
      items.add(
        ReviewItem(
          id: 'data.belowMinSeats',
          text:
              '${c.planLabel} with ${c.currentSeats} seats is below the plan minimum of '
              '${plan.minSeats}. Check the contract.',
          tone: ItemTone.concern,
          evidence: [_customerEvidence(c)],
        ),
      );
    }

    if (ctx.contracts.isNotEmpty) {
      final last = ctx.contracts.last;
      if (last.seats != c.currentSeats ||
          (last.arr - c.currentArr).abs() > 1 ||
          last.planLabel != c.planLabel) {
        items.add(
          ReviewItem(
            id: 'data.contractMismatch',
            text:
                'CRM record (${c.planLabel}, ${c.currentSeats} seats, '
                '${_usd.format(c.currentArr)}) disagrees with the latest contract term '
                '(${last.planLabel}, ${last.seats} seats, ${_usd.format(last.arr)}).',
            tone: ItemTone.concern,
            evidence: [_customerEvidence(c)],
          ),
        );
      }
    }

    final latestUsage = ctx.usage.isEmpty ? null : ctx.usage.last;
    if (latestUsage != null && latestUsage.seatsLicensed != c.currentSeats) {
      items.add(
        ReviewItem(
          id: 'data.usageSeats',
          text:
              'Usage export shows ${latestUsage.seatsLicensed} licensed seats, the CRM '
              '${c.currentSeats}.',
          tone: ItemTone.concern,
          evidence: [_usageEvidence(latestUsage), _customerEvidence(c)],
        ),
      );
    }

    final agingIds = dataset.arAgingOf(c.id).map((a) => a.invoiceId).toSet();
    final unpaidIds = ctx.invoices.where((i) => i.isUnpaid).map((i) => i.id).toSet();
    final disagreeing = agingIds.union(unpaidIds).difference(agingIds.intersection(unpaidIds));
    if (export.sources.containsKey(DataSource.arAging) && disagreeing.isNotEmpty) {
      items.add(
        ReviewItem(
          id: 'data.agingMismatch',
          text: 'Invoices and the AR aging report disagree on: ${disagreeing.join(', ')}.',
          tone: ItemTone.concern,
        ),
      );
    }

    final cancellations = ctx.sensitiveTickets.where(
      (f) => f.signals.contains(SensitiveSignal.cancellation),
    );
    if (c.isActive && cancellations.isNotEmpty) {
      items.add(
        ReviewItem(
          id: 'data.cancelButActive',
          text:
              'The CRM shows the account active'
              '${c.renewalDate == null ? '' : ' and renewing ${_date.format(c.renewalDate!)}'}, '
              'but ${cancellations.map((f) => f.ticket.id).join(', ')} asks to cancel or not '
              'renew. Records disagree: confirm with the customer and Support.',
          tone: ItemTone.caution,
          evidence: [for (final f in cancellations) _ticketEvidence(f.ticket)],
          requiresExplicitApproval: true,
        ),
      );
    }

    if (dataset.npsOf(c.id).isEmpty && export.sources.containsKey(DataSource.nps)) {
      items.add(
        const ReviewItem(
          id: 'data.noNps',
          text: 'No NPS responses: sentiment is unknown, not neutral.',
          tone: ItemTone.neutral,
        ),
      );
    }

    if (items.isEmpty) {
      items.add(
        const ReviewItem(
          id: 'data.none',
          text: 'No contradictions found between the exports for this account.',
          tone: ItemTone.neutral,
        ),
      );
    }
    return ReviewSection(kind: ReviewSectionKind.dataIssues, items: items);
  }

  ReviewSection _agenda(_Context ctx) {
    final hasExpansion =
        ctx.expansionTickets.isNotEmpty || ctx.avgUtilisation(ctx.lastMonths(3)) >= highUtilisation;
    final days = ctx.daysToRenewal;
    final items = [
      const ReviewItem(
        id: 'agenda.results',
        text:
            'Results since our last review: invoices sent, payments collected and team '
            'adoption.',
        audience: Audience.customerDefault,
        tone: ItemTone.neutral,
      ),
      const ReviewItem(
        id: 'agenda.feedback',
        text: 'Your feedback: what is working, what is not, and any open support questions.',
        audience: Audience.customerDefault,
        tone: ItemTone.neutral,
      ),
      const ReviewItem(
        id: 'agenda.adoption',
        text:
            'Getting more from Ledgerline: features included in your plan that could save '
            'your team time.',
        audience: Audience.customerDefault,
        tone: ItemTone.neutral,
      ),
      if (hasExpansion)
        const ReviewItem(
          id: 'agenda.growth',
          text:
              'Your plans for the next quarter: team growth, new offices and the seats or '
              'features that needs.',
          audience: Audience.customerDefault,
          tone: ItemTone.neutral,
        ),
      if (days != null && days >= 0 && days <= 180)
        const ReviewItem(
          id: 'agenda.renewal',
          text: 'Looking ahead to your renewal.',
          audience: Audience.customerDefault,
          tone: ItemTone.neutral,
        ),
      const ReviewItem(
        id: 'agenda.next',
        text: 'Agreed next steps and owners for next quarter.',
        audience: Audience.customerDefault,
        tone: ItemTone.neutral,
      ),
    ];
    return ReviewSection(kind: ReviewSectionKind.agenda, items: items);
  }

  // ---------------------------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------------------------

  List<DataSource> _missing(List<DataSource> needed) => [
    for (final s in needed)
      if (!export.sources.containsKey(s)) s,
  ];

  String? _ticketRange() {
    if (dataset.tickets.isEmpty) return null;
    var from = dataset.tickets.first.createdAt;
    var to = from;
    for (final t in dataset.tickets) {
      if (t.createdAt.isBefore(from)) from = t.createdAt;
      if (t.createdAt.isAfter(to)) to = t.createdAt;
    }
    return '${_date.format(from)} and ${_date.format(to)}';
  }

  static String _excerpt(String text, [int max = 160]) {
    final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flat.length <= max ? flat : '${flat.substring(0, max)}…';
  }

  static String _isoDate(DateTime d) => d.toIso8601String().substring(0, 10);

  static EvidenceRef _customerEvidence(Customer c) => EvidenceRef(
    source: DataSource.customers,
    recordId: c.id,
    summary:
        '${c.planLabel}, ${c.currentSeats} seats, ARR ${_usd.format(c.currentArr)}, '
        'renewal ${c.renewalDate == null ? 'n/a' : _isoDate(c.renewalDate!)}, '
        'status ${c.status}',
  );

  static EvidenceRef _contactEvidence(Contact p) => EvidenceRef(
    source: DataSource.contacts,
    recordId: p.id,
    summary: '${p.fullName}, ${p.role}, ${p.email}, ${p.status}',
  );

  static EvidenceRef _usageEvidence(UsageMonth u) => EvidenceRef(
    source: DataSource.usage,
    recordId: '${u.customerId} ${_isoDate(u.month).substring(0, 7)}',
    summary:
        '${u.activeUsers}/${u.seatsLicensed} active, ${u.logins} logins, '
        '${u.invoicesSent} invoices, ${_usd.format(u.paymentsCollectedUsd)} collected',
  );

  static EvidenceRef _ticketEvidence(Ticket t) => EvidenceRef(
    source: DataSource.tickets,
    recordId: t.id,
    summary:
        '${_isoDate(t.createdAt)}, ${t.category.isEmpty ? 'untagged' : t.category}, '
        '${t.priority}, ${t.status}, from ${t.requesterName}: ${_excerpt(t.body, 300)}',
  );

  static EvidenceRef _invoiceEvidence(Invoice i) => EvidenceRef(
    source: DataSource.invoices,
    recordId: i.id,
    summary:
        '${i.type}, ${_usd.format(i.amount)}, issued ${_isoDate(i.issueDate)}, '
        'due ${i.dueDate == null ? 'n/a' : _isoDate(i.dueDate!)}, status ${i.status}'
        '${i.paidDate == null ? '' : ', paid ${_isoDate(i.paidDate!)}'}',
  );

  static EvidenceRef _paymentEvidence(PaymentMatch m) => EvidenceRef(
    source: DataSource.payments,
    recordId: m.payment.id,
    summary:
        '${_usd.format(m.payment.amount)} received ${_isoDate(m.payment.receivedDate)} '
        'by ${m.payment.method} from "${m.payment.payerName}", memo "${m.payment.memo}", '
        'not applied to any invoice',
  );
}

class _TicketFinding<T> {
  const _TicketFinding(this.ticket, this.signals);

  final Ticket ticket;
  final List<T> signals;
}

/// Per-customer data, sorted and computed once.
class _Context {
  _Context(ReviewGenerator generator, this.customer)
    : _generator = generator,
      contacts = generator.dataset.contactsOf(customer.id),
      contracts = generator.dataset.contractsOf(customer.id),
      usage = generator.dataset.usageOf(customer.id),
      tickets = generator.dataset.ticketsOf(customer.id),
      invoices = generator.dataset.invoicesOf(customer.id);

  final ReviewGenerator _generator;
  final Customer customer;
  final List<Contact> contacts;
  final List<ContractTerm> contracts;
  final List<UsageMonth> usage;
  final List<Ticket> tickets;
  final List<Invoice> invoices;

  List<Contact> get activeContacts => contacts.where((p) => p.isActive).toList();

  int? get daysToRenewal => customer.renewalDate?.difference(_generator._today).inDays;

  /// Past due per the ledger status, or still open after its due date at the export date.
  bool isPastDue(Invoice i) =>
      i.isPastDuePerRecords ||
      (i.status == 'open' &&
          i.dueDate != null &&
          i.dueDate!.isBefore(_generator.export.exportDate));

  List<UsageMonth> lastMonths(int count) =>
      usage.length <= count ? usage : usage.sublist(usage.length - count);

  /// [count] months ending [skip] months before the latest.
  List<UsageMonth> monthsBefore(int skip, int count) {
    final end = usage.length - skip;
    if (end <= 0) return const [];
    return usage.sublist(math.max(0, end - count), end);
  }

  double avgUtilisation(List<UsageMonth> months) =>
      months.isEmpty ? 0 : months.fold<double>(0, (s, u) => s + u.utilisation) / months.length;

  /// Change in average utilisation (percentage points), last 6 months vs the 6 before.
  double? get utilisationChangePp {
    final prior = monthsBefore(6, 6);
    if (prior.length < 6) return null;
    return (avgUtilisation(lastMonths(6)) - avgUtilisation(prior)) * 100;
  }

  late final List<_TicketFinding<SensitiveSignal>> sensitiveTickets = [
    for (final t in tickets)
      if (sensitiveSignalsIn('${t.subject}\n${t.body}') case final s when s.isNotEmpty)
        _TicketFinding(t, s),
  ];

  late final List<_TicketFinding<ExpansionSignal>> expansionTickets = [
    for (final t in tickets)
      if (expansionSignalsIn('${t.subject}\n${t.body}') case final s when s.isNotEmpty)
        _TicketFinding(t, s),
  ];

  int get requestersNotInContacts {
    final emails = contacts.map((p) => p.email.toLowerCase()).toSet();
    return tickets.where((t) => !emails.contains(t.requesterEmail.toLowerCase())).length;
  }
}
