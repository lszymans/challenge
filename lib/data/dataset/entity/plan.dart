/// Plans and the internal price list from `docs/pricing_and_packaging.md` (prices from
/// 1 Jan 2025).
enum Plan {
  core(label: 'Core', pricePerSeatMonth: 47, platformFee: 0, minSeats: 8),
  growth(label: 'Growth', pricePerSeatMonth: 68, platformFee: 0, minSeats: 12),
  enterprise(label: 'Enterprise', pricePerSeatMonth: 88, platformFee: 12000, minSeats: 20);

  const Plan({
    required this.label,
    required this.pricePerSeatMonth,
    required this.platformFee,
    required this.minSeats,
  });

  final String label;
  final int pricePerSeatMonth;
  final int platformFee;
  final int minSeats;

  bool get includesRetainers => this != Plan.core;
  bool get includesMilestones => this != Plan.core;

  Plan? get next => switch (this) {
    Plan.core => Plan.growth,
    Plan.growth => Plan.enterprise,
    Plan.enterprise => null,
  };

  /// List-price ARR for [seats] on this plan.
  int arrFor(int seats) => seats * pricePerSeatMonth * 12 + platformFee;

  static Plan? parse(String value) {
    final text = value.trim().toLowerCase();
    for (final plan in values) {
      if (plan.label.toLowerCase() == text) return plan;
    }
    return null;
  }
}
