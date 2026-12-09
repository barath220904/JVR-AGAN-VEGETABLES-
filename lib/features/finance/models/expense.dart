import '../../../core/widgets/app_icons.dart';

enum ExpenseCategory {
  labour('Labour', 'Labour and wages', AppIcons.users),
  transport('Transport', 'Transport and loading', AppIcons.truck),
  fuel('Fuel', 'Fuel (diesel)', AppIcons.receipt),
  rent('Rent', 'Shop rent', AppIcons.store),
  utilities('Utilities', 'Other', AppIcons.activity),
  packing('Packing', 'Other', AppIcons.box),
  marketFee('Market fee', 'Market committee fee', AppIcons.store),
  other('Other', 'Other', AppIcons.receipt);

  const ExpenseCategory(this.label, this.groupLabel, this.icon);

  /// Chip label on the Add expense form.
  final String label;

  /// Bucket used by the "By category" chart on the Expenses screen.
  final String groupLabel;
  final String icon;
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.method,
    required this.date,
    required this.amount,
    this.isLive = false,
  });

  final String id;
  final String title;
  final ExpenseCategory category;
  final String method;
  final DateTime date;
  final int amount;
  final bool isLive;
}
