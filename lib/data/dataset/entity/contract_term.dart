import 'row_reader.dart';

class ContractTerm {
  const ContractTerm({
    required this.customerId,
    required this.termStart,
    required this.termEnd,
    required this.planLabel,
    required this.seats,
    required this.pricePerSeatMonth,
    required this.platformFee,
    required this.arr,
    required this.changeType,
    required this.priorArr,
  });

  factory ContractTerm.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return ContractTerm(
      customerId: r.str('customer_id'),
      termStart: r.date('term_start'),
      termEnd: r.dateOrNull('term_end'),
      planLabel: r.raw('plan'),
      seats: r.integer('seats'),
      pricePerSeatMonth: r.decimalOrNull('price_per_seat_per_month') ?? 0,
      platformFee: r.decimalOrNull('platform_fee') ?? 0,
      arr: r.decimal('arr'),
      changeType: r.raw('change_type'),
      priorArr: r.decimalOrNull('prior_arr'),
    );
  }

  final String customerId;
  final DateTime termStart;
  final DateTime? termEnd;
  final String planLabel;
  final int seats;
  final double pricePerSeatMonth;
  final double platformFee;
  final double arr;

  /// new / renewal / expansion / contraction / in force at 1 Jan 2023.
  final String changeType;
  final double? priorArr;
}
