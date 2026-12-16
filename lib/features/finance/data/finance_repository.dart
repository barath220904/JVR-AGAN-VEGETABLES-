import '../../../core/data/change_source.dart';
import '../models/finance_models.dart';

/// Money entries and expenses.
abstract class FinanceRepository implements ChangeSource {
  Future<List<MoneyEntry>> fetchEntries();
  Future<void> addEntry(MoneyEntry entry);
  Future<List<Expense>> fetchExpenses();
  Future<void> addExpense(Expense expense);
}
