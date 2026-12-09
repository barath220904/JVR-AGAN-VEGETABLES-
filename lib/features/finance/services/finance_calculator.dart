import '../../../core/utils/date_format.dart';
import '../../orders/models/order.dart';
import '../models/expense.dart';
import '../models/ledger_entry.dart';
import '../models/money_transaction.dart';
import '../models/party.dart';

/// Customer with the figures every receivable screen needs.
class CustomerAccount {
  const CustomerAccount({
    required this.customer,
    required this.balance,
    required this.lastPayment,
    required this.billedThisMonth,
    required this.daysToDue,
  });

  final Customer customer;
  final int balance;
  final LedgerEntry? lastPayment;
  final int billedThisMonth;

  /// Days until [Customer.dueDate]; negative when overdue; null when no due date.
  final int? daysToDue;

  bool get hasBalance => balance > 0;
  bool get isOverdue => hasBalance && daysToDue != null && daysToDue! < 0;
  int get overdueDays => isOverdue ? -daysToDue! : 0;
  bool get dueThisWeek => hasBalance && daysToDue != null && daysToDue! >= 0 && daysToDue! <= 7;

  String get dueLabel {
    if (daysToDue == null) return 'No due date';
    if (daysToDue! < 0) return 'Overdue ${-daysToDue!} days';
    if (daysToDue == 0) return 'Due today';
    return 'Due in $daysToDue days';
  }
}

class SupplierAccount {
  const SupplierAccount({
    required this.supplier,
    required this.balance,
    required this.lastPayment,
    required this.boughtThisMonth,
    required this.daysToDue,
  });

  final Supplier supplier;
  final int balance;
  final LedgerEntry? lastPayment;
  final int boughtThisMonth;
  final int? daysToDue;

  bool get hasBalance => balance > 0;
  bool get isOverdue => hasBalance && daysToDue != null && daysToDue! < 0;

  String get dueLabel {
    if (daysToDue == null) return 'No due date';
    if (daysToDue! < 0) return 'Overdue ${-daysToDue!} days';
    if (daysToDue == 0) return 'Due today';
    return 'Due in $daysToDue days';
  }
}

class CategoryTotal {
  const CategoryTotal(this.name, this.amount);
  final String name;
  final int amount;
}

/// All money maths for the app. Pure Dart: no Flutter imports, easy to unit-test
/// and to replace with server-side values later.
class FinanceCalculator {
  const FinanceCalculator();

  // ── Ledgers ───────────────────────────────────────────────────────────────

  int balance(int opening, Iterable<LedgerEntry> entries) =>
      opening + entries.fold(0, (sum, e) => sum + e.delta);

  /// Chronological lines with the running balance after each entry.
  List<LedgerLine> ledgerLines(int opening, Iterable<LedgerEntry> entries) {
    final sorted = entries.toList()..sort((a, b) => a.date.compareTo(b.date));
    var running = opening;
    final lines = <LedgerLine>[];
    for (final e in sorted) {
      running += e.delta;
      lines.add(LedgerLine(e, running));
    }
    return lines;
  }

  /// Newest first, as shown on the ledger screens.
  List<LedgerLine> ledgerNewestFirst(int opening, Iterable<LedgerEntry> entries, {bool paymentsOnly = false}) {
    final lines = ledgerLines(opening, entries).reversed;
    return (paymentsOnly ? lines.where((l) => l.entry.isPayment) : lines).toList();
  }

  // ── Payments ──────────────────────────────────────────────────────────────

  /// Returns an error message when [amount] is not a valid partial or full payment.
  String? validatePayment(int balanceDue, int amount, {String over = 'Amount is more than the balance due'}) {
    if (amount <= 0) return 'Please enter the amount';
    if (amount > balanceDue) return over;
    return null;
  }

  int balanceAfter(int balanceDue, int amount) => (balanceDue - amount).clamp(0, balanceDue);

  /// Splits a customer payment across their open orders, oldest delivery first.
  /// Anything left after every order is settled is an old-balance payment and is
  /// not allocated. Returns orderId -> rupees applied.
  Map<String, int> allocateToOrders(Iterable<Order> customerOrders, int amount) {
    final open = customerOrders.where((o) => o.status != OrderStatus.cancelled && o.due > 0).toList()
      ..sort((a, b) => a.placedAt.compareTo(b.placedAt));
    final applied = <String, int>{};
    var left = amount;
    for (final o in open) {
      if (left <= 0) break;
      final take = left < o.due ? left : o.due;
      applied[o.id] = take;
      left -= take;
    }
    return applied;
  }

  // ── Accounts ──────────────────────────────────────────────────────────────

  CustomerAccount customerAccount(Customer c, Iterable<LedgerEntry> allEntries, DateTime today) {
    final mine = allEntries.where((e) => e.partyId == c.id).toList();
    final payments = mine.where((e) => e.type == LedgerType.payment).toList()..sort((a, b) => b.date.compareTo(a.date));
    final billed = mine
        .where((e) => e.type == LedgerType.sale && e.date.year == today.year && e.date.month == today.month)
        .fold(0, (s, e) => s + e.amount);
    return CustomerAccount(
      customer: c,
      balance: balance(c.openingBalance, mine),
      lastPayment: payments.isEmpty ? null : payments.first,
      billedThisMonth: billed,
      daysToDue: c.dueDate == null ? null : _dayDiff(c.dueDate!, today),
    );
  }

  SupplierAccount supplierAccount(Supplier s, Iterable<LedgerEntry> allEntries, DateTime today) {
    final mine = allEntries.where((e) => e.partyId == s.id).toList();
    final payments = mine.where((e) => e.type == LedgerType.supplierPayment).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final bought = mine
        .where((e) => e.type == LedgerType.purchase && e.date.year == today.year && e.date.month == today.month)
        .fold(0, (sum, e) => sum + e.amount);
    return SupplierAccount(
      supplier: s,
      balance: balance(s.openingBalance, mine),
      lastPayment: payments.isEmpty ? null : payments.first,
      boughtThisMonth: bought,
      daysToDue: s.dueDate == null ? null : _dayDiff(s.dueDate!, today),
    );
  }

  int _dayDiff(DateTime due, DateTime today) =>
      DateTime(due.year, due.month, due.day).difference(DateTime(today.year, today.month, today.day)).inDays;

  int totalOwedByCustomers(Iterable<CustomerAccount> a) => a.where((x) => x.hasBalance).fold(0, (s, x) => s + x.balance);
  int overdueFromCustomers(Iterable<CustomerAccount> a) => a.where((x) => x.isOverdue).fold(0, (s, x) => s + x.balance);
  int totalOwedToSuppliers(Iterable<SupplierAccount> a) => a.where((x) => x.hasBalance).fold(0, (s, x) => s + x.balance);

  // ── Period figures ────────────────────────────────────────────────────────

  /// Backend baseline plus anything recorded in this session.
  PeriodSummary periodSummary(
    PeriodSummary baseline,
    Iterable<LedgerEntry> entries,
    Iterable<Expense> expenses,
  ) {
    var sales = 0, collected = 0, spent = 0;
    for (final e in entries.where((e) => e.isLive)) {
      if (e.type == LedgerType.sale) sales += e.amount;
      if (e.type == LedgerType.cancellation) sales -= e.amount;
      if (e.type == LedgerType.payment) collected += e.amount;
    }
    for (final x in expenses.where((x) => x.isLive)) {
      spent += x.amount;
    }
    return baseline.plus(sales: sales, collected: collected, expenses: spent);
  }

  int collectedOn(DateTime day, Iterable<LedgerEntry> entries) => entries
      .where((e) => e.type == LedgerType.payment && AppDates.sameDay(e.date, day))
      .fold(0, (s, e) => s + e.amount);

  int supplierPaidOn(DateTime day, Iterable<LedgerEntry> entries) => entries
      .where((e) => e.type == LedgerType.supplierPayment && AppDates.sameDay(e.date, day))
      .fold(0, (s, e) => s + e.amount);

  int expensesOn(DateTime day, Iterable<Expense> expenses) =>
      expenses.where((x) => AppDates.sameDay(x.date, day)).fold(0, (s, x) => s + x.amount);

  /// Only money that really moved: collected - supplier payments - expenses.
  int netCash({required int collected, required int supplierPaid, required int expenses}) =>
      collected - supplierPaid - expenses;

  // ── Expenses ──────────────────────────────────────────────────────────────

  List<CategoryTotal> categoryBreakdown(Map<String, int> baseline, Iterable<Expense> expenses) {
    final totals = Map<String, int>.from(baseline);
    for (final x in expenses.where((x) => x.isLive)) {
      totals.update(x.category.groupLabel, (v) => v + x.amount, ifAbsent: () => x.amount);
    }
    final list = totals.entries.map((e) => CategoryTotal(e.key, e.value)).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  // ── Transactions ──────────────────────────────────────────────────────────

  List<MoneyTransaction> transactions({
    required Iterable<LedgerEntry> entries,
    required Iterable<Expense> expenses,
    required Map<String, String> partyNames,
  }) {
    final out = <MoneyTransaction>[
      for (final e in entries.where((e) => e.isPayment))
        MoneyTransaction(
          id: e.id,
          kind: e.type == LedgerType.payment ? TransactionKind.collection : TransactionKind.supplierPayment,
          who: partyNames[e.partyId] ?? 'Unknown',
          related: e.subtitle,
          method: e.method?.label ?? '',
          at: e.date,
          amount: e.amount,
        ),
      for (final x in expenses)
        MoneyTransaction(
          id: x.id,
          kind: TransactionKind.expense,
          who: x.title,
          related: x.category.label,
          method: x.method,
          at: x.date,
          amount: x.amount,
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));
    return out;
  }

  int moneyInOn(DateTime day, Iterable<MoneyTransaction> tx) =>
      tx.where((t) => t.isIncoming && AppDates.sameDay(t.at, day)).fold(0, (s, t) => s + t.amount);

  int moneyOutOn(DateTime day, Iterable<MoneyTransaction> tx) =>
      tx.where((t) => !t.isIncoming && AppDates.sameDay(t.at, day)).fold(0, (s, t) => s + t.amount);
}
