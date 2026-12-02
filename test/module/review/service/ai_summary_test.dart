import 'dart:convert';

import 'package:challenge/data/review/entity/ai_suggestion.dart';
import 'package:challenge/data/review/entity/review_pack.dart';
import 'package:challenge/module/review/service/ai_apply.dart';
import 'package:challenge/module/review/service/ai_summary.dart';
import 'package:challenge/module/review/service/review_content.dart';
import 'package:challenge/module/review/service/review_generator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helper/fixtures.dart';

void main() {
  final fixtures = loadFixtures();
  final dataset = fixtures.dataset;

  Map<String, dynamic> summary(String id) =>
      anonymisedSummary(dataset: dataset, export: fixtures.export, customerId: id);

  /// Every string value that would leave, however deeply nested.
  Iterable<String> strings(Object? value) sync* {
    if (value is String) yield value;
    if (value is Map) yield* value.values.expand(strings);
    if (value is List) yield* value.expand(strings);
  }

  test('only dates, the customer ID and fixed category words are sent', () {
    const words = {
      'Core', 'Growth', 'Enterprise', 'Unknown', 'How-to', 'Billing', 'Bug', 'Account change',
      'Uncategorised', 'Other', 'low', 'normal', 'high', 'urgent', 'other', 'cancellation',
      'legal', 'dataExposure', 'chargeback', 'ownershipChange', 'sso', 'api', 'multiEntity',
      'retainers', 'milestones', 'seats', 'upgrade', //
    };
    final allowed = RegExp(r'^(C\d{4}|\d{4}-\d{2}(-\d{2})?)$');

    for (final customer in dataset.customers) {
      for (final value in strings(summary(customer.id))) {
        expect(words.contains(value) || allowed.hasMatch(value), isTrue, reason: value);
      }
    }
  });

  test('names, contacts, ticket text and amounts stay in the app', () {
    final sent = jsonEncode(summary('C1273'));
    final customer = dataset.customersById['C1273']!;

    expect(sent, isNot(contains('Jessop')));
    expect(sent, isNot(contains(customer.accountManager)));
    for (final contact in dataset.contactsOf('C1273')) {
      expect(sent, isNot(contains(contact.lastName)));
      expect(sent, isNot(contains(contact.email)));
    }
    for (final ticket in dataset.ticketsOf('C1273')) {
      expect(sent, isNot(contains(ticket.body.substring(0, 20))));
    }
    expect(sent, isNot(contains('62688')));
    expect(sent, isNot(contains('INV-')));
  });

  test('risk signals still reach Claude as categories', () {
    final billing = summary('C1273')['billing'] as Map<String, dynamic>;
    expect(billing['pastDueInvoices'], 1);
    expect(billing['possibleUnappliedPayments'], 1);

    final tickets = summary('C1348')['tickets'] as Map<String, dynamic>;
    expect('${tickets['signals']}', contains('cancellation'));
  });

  test('AI themes stay internal and AI agenda is off until switched on', () {
    final pack = ReviewGenerator(
      dataset: dataset,
      export: fixtures.export,
      now: DateTime(2026, 11, 2),
    ).generate('C1273');
    final suggestion = AiSuggestion(
      ticketThemes: const ['AI THEME'],
      watchOut: const ['AI WATCH', 'AI SECOND'],
      agenda: const ['AI AGENDA'],
      model: 'm',
      inputTokens: 1,
      outputTokens: 1,
      costUsd: null,
      requestedAt: DateTime(2026),
    );
    var applied = pack;
    for (final part in [...AiPart.values, ...AiPart.values]) {
      applied = applySuggestion(applied, suggestion, part);
    }

    final theme = applied.allItems.singleWhere((i) => i.id == 'support.ai.0');
    expect(theme.audience, Audience.internalOnly);
    expect(theme.requiresExplicitApproval, isTrue);
    expect(
      applied.allItems.singleWhere((i) => i.id == 'agenda.ai.0').audience,
      Audience.customerOptional,
    );
    expect(applied.watchOut, pack.watchOut);
    expect(applied.aiWatchOut, ['AI WATCH', 'AI SECOND']);
    expect(ReviewPack.fromJson(applied.toJson()).aiWatchOut, ['AI WATCH', 'AI SECOND']);
    final deck =
        '${customerDeck(
          pack: applied,
          decisions: const {},
          preparedBy: 'x',
          date: DateTime(2026),
        )}';
    expect(deck, isNot(contains('AI ')));
  });

  test('a watch-out stored as one sentence still loads', () {
    expect(AiSuggestion.fromJson({'watchOut': 'One sentence.'}).watchOut, ['One sentence.']);
    expect(AiSuggestion.fromJson({}).watchOut, isEmpty);
  });
}
