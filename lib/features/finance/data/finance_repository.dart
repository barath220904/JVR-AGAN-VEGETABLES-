import '../../../core/data/change_source.dart';
import '../models/expense.dart';
import '../models/ledger_entry.dart';
import '../models/money_transaction.dart';
import '../models/party.dart';

abstract class FinanceRepository implements ChangeSource {
  Future<List<Customer>> fetchCustomers();
  Future<List<Supplier>> fetchSuppliers();
  Future<List<LedgerEntry>> fetchLedger();
  Future<List<Expense>> fetchExpenses();

  /// Aggregates computed by the backend for the dashboard periods.
  Future<Map<DashboardPeriod, PeriodSummary>> fetchPeriodBaselines();

  /// Month-to-date expense totals by category group.
  Future<Map<String, int>> fetchExpenseCategoryBaseline();

  Future<void> recordCustomerPayment({
    required String customerId,
    required int amount,
    required PayMethod method,
    required DateTime date,
    String? reference,
  });

  Future<void> paySupplier({
    required String supplierId,
    required int amount,
    required PayMethod method,
    required DateTime date,
    String? note,
  });

  Future<void> addExpense({
    required String title,
    required int amount,
    required ExpenseCategory category,
    required PayMethod method,
    required DateTime date,
  });
}
