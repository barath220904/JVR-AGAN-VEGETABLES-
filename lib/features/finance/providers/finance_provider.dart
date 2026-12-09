import '../../../core/state/repo_notifier.dart';
import '../../../core/utils/app_clock.dart';
import '../data/finance_repository.dart';
import '../models/expense.dart';
import '../models/ledger_entry.dart';
import '../models/money_transaction.dart';
import '../models/party.dart';
import '../services/finance_calculator.dart';

/// Customer receivables, supplier payables, expenses and transactions.
/// All arithmetic is delegated to [FinanceCalculator]; this class only stores data.
class FinanceProvider extends RepoNotifier {
  FinanceProvider(this._repo, {this.calc = const FinanceCalculator()}) : super(_repo.changes);

  final FinanceRepository _repo;
  final FinanceCalculator calc;

  List<Customer> _customers = const [];
  List<Supplier> _suppliers = const [];
  List<LedgerEntry> _ledger = const [];
  List<Expense> _expenses = const [];
  Map<DashboardPeriod, PeriodSummary> _baselines = const {};
  Map<String, int> _categoryBaseline = const {};

  List<CustomerAccount> _customerAccounts = const [];
  List<SupplierAccount> _supplierAccounts = const [];
  List<MoneyTransaction> _transactions = const [];

  List<Customer> get customers => _customers;
  List<Supplier> get suppliers => _suppliers;
  List<LedgerEntry> get ledger => _ledger;
  List<Expense> get expenses => _expenses;

  /// Customers with their current balance, largest first.
  List<CustomerAccount> get customerAccounts => _customerAccounts;
  List<SupplierAccount> get supplierAccounts => _supplierAccounts;
  List<MoneyTransaction> get transactions => _transactions;

  @override
  Future<void> fetch() async {
    final results = await Future.wait<Object>([
      _repo.fetchCustomers(),
      _repo.fetchSuppliers(),
      _repo.fetchLedger(),
      _repo.fetchExpenses(),
      _repo.fetchPeriodBaselines(),
      _repo.fetchExpenseCategoryBaseline(),
    ]);
    _customers = results[0] as List<Customer>;
    _suppliers = results[1] as List<Supplier>;
    _ledger = results[2] as List<LedgerEntry>;
    _expenses = results[3] as List<Expense>;
    _baselines = results[4] as Map<DashboardPeriod, PeriodSummary>;
    _categoryBaseline = results[5] as Map<String, int>;
    _recompute();
  }

  void _recompute() {
    final today = AppClock.today();
    _customerAccounts = _customers.map((c) => calc.customerAccount(c, _ledger, today)).toList()
      ..sort((a, b) => b.balance.compareTo(a.balance));
    _supplierAccounts = _suppliers.map((s) => calc.supplierAccount(s, _ledger, today)).toList()
      ..sort((a, b) => b.balance.compareTo(a.balance));
    _transactions = calc.transactions(
      entries: _ledger,
      expenses: _expenses,
      partyNames: {
        for (final c in _customers) c.id: c.name,
        for (final s in _suppliers) s.id: '${s.name}, ${s.village}',
      },
    );
  }

  // ── Lookups ──
  CustomerAccount? customerAccount(String id) {
    for (final a in _customerAccounts) {
      if (a.customer.id == id) return a;
    }
    return null;
  }

  SupplierAccount? supplierAccount(String id) {
    for (final a in _supplierAccounts) {
      if (a.supplier.id == id) return a;
    }
    return null;
  }

  List<LedgerLine> customerLedger(String id, {bool paymentsOnly = false}) {
    final c = _customers.where((c) => c.id == id);
    if (c.isEmpty) return const [];
    return calc.ledgerNewestFirst(c.first.openingBalance, _ledger.where((e) => e.partyId == id), paymentsOnly: paymentsOnly);
  }

  List<LedgerLine> supplierLedger(String id, {bool paymentsOnly = false}) {
    final s = _suppliers.where((s) => s.id == id);
    if (s.isEmpty) return const [];
    return calc.ledgerNewestFirst(s.first.openingBalance, _ledger.where((e) => e.partyId == id), paymentsOnly: paymentsOnly);
  }

  // ── Totals ──
  int get totalReceivable => calc.totalOwedByCustomers(_customerAccounts);
  int get overdueReceivable => calc.overdueFromCustomers(_customerAccounts);
  int get customersOwing => _customerAccounts.where((a) => a.hasBalance).length;
  int get totalPayable => calc.totalOwedToSuppliers(_supplierAccounts);
  int get suppliersToPay => _supplierAccounts.where((a) => a.hasBalance).length;

  PeriodSummary periodSummary(DashboardPeriod p) =>
      calc.periodSummary(_baselines[p] ?? const PeriodSummary(sales: 0, collected: 0, expenses: 0), _ledger, _expenses);

  int get collectedToday => calc.collectedOn(AppClock.today(), _ledger);
  int get supplierPaidToday => calc.supplierPaidOn(AppClock.today(), _ledger);
  int get expensesToday => calc.expensesOn(AppClock.today(), _expenses);
  int get netCashToday =>
      calc.netCash(collected: collectedToday, supplierPaid: supplierPaidToday, expenses: expensesToday);

  int get moneyInToday => calc.moneyInOn(AppClock.today(), _transactions);
  int get moneyOutToday => calc.moneyOutOn(AppClock.today(), _transactions);

  List<CategoryTotal> get expenseCategories => calc.categoryBreakdown(_categoryBaseline, _expenses);
  int get expensesThisMonth => periodSummary(DashboardPeriod.monthly).expenses;
  int get expenseEntriesToday => _expenses.where((e) => e.date.day == AppClock.today().day && e.date.month == AppClock.today().month).length;

  // ── Mutations ──
  Future<void> recordCustomerPayment({
    required String customerId,
    required int amount,
    required PayMethod method,
    required DateTime date,
    String? reference,
  }) async {
    await _repo.recordCustomerPayment(
        customerId: customerId, amount: amount, method: method, date: date, reference: reference);
    await refresh();
  }

  Future<void> paySupplier({
    required String supplierId,
    required int amount,
    required PayMethod method,
    required DateTime date,
    String? note,
  }) async {
    await _repo.paySupplier(supplierId: supplierId, amount: amount, method: method, date: date, note: note);
    await refresh();
  }

  Future<void> addExpense({
    required String title,
    required int amount,
    required ExpenseCategory category,
    required PayMethod method,
    required DateTime date,
  }) async {
    await _repo.addExpense(title: title, amount: amount, category: category, method: method, date: date);
    await refresh();
  }
}
