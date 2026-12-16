/// One line of a store's account: money I gave to it or got from it.
class MoneyEntry {
  const MoneyEntry({required this.storeId, required this.gave, required this.amount, required this.at, this.note = ''});

  final String storeId;

  /// True for "I gave" (the store owes me more), false for "I got".
  final bool gave;
  final int amount;
  final DateTime at;
  final String note;

  /// Effect on what the store has to give me.
  int get signed => gave ? amount : -amount;
}

/// What the money was spent on; [label] is shown to the user.
enum ExpenseCategory {
  wages('Wages'),
  diesel('Diesel'),
  transport('Transport'),
  rent('Rent'),
  packing('Packing'),
  food('Tea and food'),
  other('Other');

  const ExpenseCategory(this.label);
  final String label;
}

/// One business expense in whole rupees.
class Expense {
  const Expense({required this.category, required this.amount, required this.at, this.note = ''});

  final ExpenseCategory category;
  final int amount;
  final DateTime at;
  final String note;

  /// The note if there is one, otherwise the category name.
  String get title => note.isEmpty ? category.label : note;
}
