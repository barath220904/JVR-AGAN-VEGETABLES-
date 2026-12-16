import '../../../core/state/repo_notifier.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../data/finance_repository.dart';
import '../models/finance_models.dart';

/// Money figures for the owner: entries, expenses and totals.
class FinanceProvider extends RepoNotifier {
  FinanceProvider(this._repo) : super(_repo.changes);
  final FinanceRepository _repo;

  List<MoneyEntry> entries = const [];
  List<Expense> expenses = const [];

  @override
  /// Entries are kept oldest first (for running balances), expenses newest first.
  Future<void> fetch() async {
    final r = await Future.wait<Object>([_repo.fetchEntries(), _repo.fetchExpenses()]);
    entries = (r[0] as List<MoneyEntry>).toList()..sort((a, b) => a.at.compareTo(b.at));
    expenses = (r[1] as List<Expense>).toList()..sort((a, b) => b.at.compareTo(a.at));
  }

  /// Positive: the store has to give me. Negative: I have to give the store.
  int balanceOf(String storeId) => entries.where((e) => e.storeId == storeId).fold(0, (s, e) => s + e.signed);

  /// A store's entries, newest first, each with the balance right after it.
  List<({MoneyEntry entry, int balance})> statement(String storeId) {
    var balance = 0;
    final out = [
      for (final e in entries.where((e) => e.storeId == storeId)) (entry: e, balance: balance += e.signed),
    ];
    return out.reversed.toList();
  }

  /// The balance of every store that has entries.
  Iterable<int> get _balances => entries.map((e) => e.storeId).toSet().map(balanceOf);
  /// Total that stores owe the business.
  int get willGet => _balances.where((b) => b > 0).fold(0, (s, b) => s + b);
  /// Total the business owes stores, as a positive number.
  int get willGive => -_balances.where((b) => b < 0).fold<int>(0, (s, b) => s + b);

  /// Expenses dated today.
  int get spentToday =>
      expenses.where((e) => AppDates.sameDay(e.at, AppClock.now())).fold(0, (s, e) => s + e.amount);

  /// Expenses in the current month.
  int get spentThisMonth => expenses
      .where((e) => e.at.year == AppClock.now().year && e.at.month == AppClock.now().month)
      .fold(0, (s, e) => s + e.amount);

  /// Saves and reloads.
  Future<void> addEntry(MoneyEntry e) async {
    await _repo.addEntry(e);
    await refresh();
  }

  /// Saves and reloads.
  Future<void> addExpense(Expense e) async {
    await _repo.addExpense(e);
    await refresh();
  }
}
