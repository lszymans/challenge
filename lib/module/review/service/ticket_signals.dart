import '../../../data/dataset/entity/plan.dart';

/// Something in a ticket body the AM should know before the review. Ticket text is free-form
/// and unverified, so these are prompts to check, not facts.
enum SensitiveSignal {
  cancellation(
    label: 'cancellation or non-renewal',
    expectedCategory: 'Account change',
    pattern: r"\bcancel (the|our|my) (account|subscription|contract)|close (our|the) account|do ?n[o']t renew|not (to )?renew|\bterminat(e|ing|ion)\b|\bdiscontinu|switch(ing)? (over )?to (another|a different) (provider|vendor|system|tool|platform)",
  ),
  legal(
    label: 'legal action or a regulator',
    expectedCategory: null,
    pattern: r'\bour (lawyer|solicitor)s?\b|\blegal action|\bsue\b|\bregulator',
  ),
  dataExposure(
    label: 'a possible data exposure',
    expectedCategory: 'Bug',
    pattern: r"could see another client|another client's (invoices|data)|data breach|\bGDPR\b",
  ),
  chargeback(
    label: 'a chargeback or payment dispute',
    expectedCategory: 'Billing',
    pattern: 'chargeback|dispute (the|a|this) (charge|payment)',
  ),
  ownershipChange(
    label: 'an acquisition, merger or split of the business',
    expectedCategory: 'Account change',
    pattern: r"\b(our|we|we've|we have)\b( \w+){0,6} (acquisition|acquired|merger|merged|sold to)\b|parting ways|being split",
  );

  const SensitiveSignal({
    required this.label,
    required this.expectedCategory,
    required this.pattern,
  });

  final String label;

  /// Category an agent would normally use; a different tag suggests the ticket was mis-tagged.
  final String? expectedCategory;
  final String pattern;

  RegExp get regExp => RegExp(pattern, caseSensitive: false);
}

/// A ticket asking about something that may mean more seats or a higher plan.
enum ExpansionSignal {
  sso(label: 'single sign-on', minPlan: Plan.enterprise, pattern: r'\bSSO\b|single sign'),
  api(label: 'API access', minPlan: Plan.enterprise, pattern: r'\bAPI\b'),
  multiEntity(
    label: 'multi-entity (another office, branch or entity)',
    minPlan: Plan.enterprise,
    pattern: r'multi-?entity|second entity|new office|\bbranch\b|subsidiar|second (firm|company)',
  ),
  retainers(label: 'retainers', minPlan: Plan.growth, pattern: r'\bretainers?\b'),
  milestones(label: 'milestone billing', minPlan: Plan.growth, pattern: r'\bmilestones?\b'),
  seats(
    label: 'more seats or users',
    minPlan: null,
    pattern: r'more seats|add(ing)? (\d+ )?(more )?(seats|users|licen[cs]es)|new starters|extra (seats|users)',
  ),
  upgrade(label: 'an upgrade', minPlan: null, pattern: r'\bupgrad');

  const ExpansionSignal({required this.label, required this.minPlan, required this.pattern});

  final String label;

  /// Lowest plan that includes the feature; null when it is not a plan feature.
  final Plan? minPlan;
  final String pattern;

  RegExp get regExp => RegExp(pattern, caseSensitive: false);

  bool includedIn(Plan? plan) {
    final min = minPlan;
    if (min == null || plan == null) return false;
    return plan.index >= min.index;
  }
}

List<SensitiveSignal> sensitiveSignalsIn(String text) => [
  for (final s in SensitiveSignal.values)
    if (s.regExp.hasMatch(text)) s,
];

List<ExpansionSignal> expansionSignalsIn(String text) => [
  for (final s in ExpansionSignal.values)
    if (s.regExp.hasMatch(text)) s,
];
