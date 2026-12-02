import 'plan.dart';
import 'row_reader.dart';

class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.industry,
    required this.country,
    required this.employees,
    required this.plan,
    required this.planLabel,
    required this.status,
    required this.signupDate,
    required this.churnDate,
    required this.billingFrequency,
    required this.paymentMethod,
    required this.currentSeats,
    required this.currentArr,
    required this.renewalDate,
    required this.accountManager,
    required this.accountingIntegration,
  });

  factory Customer.fromRow(Map<String, String> row) {
    final r = RowReader(row);
    return Customer(
      id: r.str('customer_id'),
      name: r.str('name'),
      industry: r.raw('industry'),
      country: r.raw('country'),
      employees: r.integerOrNull('employees'),
      plan: Plan.parse(r.raw('plan')),
      planLabel: r.raw('plan'),
      status: r.raw('status'),
      signupDate: r.dateOrNull('signup_date'),
      churnDate: r.dateOrNull('churn_date'),
      billingFrequency: r.raw('billing_frequency'),
      paymentMethod: r.raw('payment_method'),
      currentSeats: r.integerOrNull('current_seats') ?? 0,
      currentArr: r.decimalOrNull('current_arr') ?? 0,
      renewalDate: r.dateOrNull('renewal_date'),
      accountManager: r.raw('account_manager'),
      accountingIntegration: r.raw('accounting_integration'),
    );
  }

  final String id;
  final String name;
  final String industry;
  final String country;
  final int? employees;

  /// Null when the export holds a plan name outside the price list; [planLabel] keeps it.
  final Plan? plan;
  final String planLabel;
  final String status;
  final DateTime? signupDate;
  final DateTime? churnDate;
  final String billingFrequency;
  final String paymentMethod;
  final int currentSeats;
  final double currentArr;
  final DateTime? renewalDate;
  final String accountManager;
  final String accountingIntegration;

  bool get isActive => status == 'active';
}
