enum TransactionKind { collection, supplierPayment, expense }

/// A row in the Transactions screen. Only real money movements appear here:
/// sales and receivables are not transactions.
class MoneyTransaction {
  const MoneyTransaction({
    required this.id,
    required this.kind,
    required this.who,
    required this.related,
    required this.method,
    required this.at,
    required this.amount,
  });

  final String id;
  final TransactionKind kind;
  final String who;
  final String related;
  final String method;
  final DateTime at;
  final int amount;

  bool get isIncoming => kind == TransactionKind.collection;
}

/// Sales/collection/expense figures for a dashboard period.
class PeriodSummary {
  const PeriodSummary({required this.sales, required this.collected, required this.expenses});
  final int sales;
  final int collected;
  final int expenses;

  /// Share of the billed sales that has actually been collected (0-100).
  int get collectedPercent => sales == 0 ? 0 : ((collected / sales) * 100).round().clamp(0, 100);

  PeriodSummary plus({int sales = 0, int collected = 0, int expenses = 0}) => PeriodSummary(
        sales: this.sales + sales,
        collected: this.collected + collected,
        expenses: this.expenses + expenses,
      );
}

enum DashboardPeriod {
  daily('Daily', "Today's"),
  weekly('Weekly', "This week's"),
  monthly('Monthly', "This month's");

  const DashboardPeriod(this.label, this.heading);
  final String label;
  final String heading;
}
