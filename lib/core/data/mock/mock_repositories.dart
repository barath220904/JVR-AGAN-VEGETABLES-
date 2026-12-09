import 'dart:async';

import '../../../features/auth/data/auth_repository.dart';
import '../../../features/auth/models/app_user.dart';
import '../../../features/auth/models/role_permissions.dart';
import '../../../features/finance/data/finance_repository.dart';
import '../../../features/finance/models/expense.dart';
import '../../../features/finance/models/ledger_entry.dart';
import '../../../features/finance/models/money_transaction.dart';
import '../../../features/finance/models/party.dart';
import '../../../features/finance/services/finance_calculator.dart';
import '../../../features/notifications/data/notification_repository.dart';
import '../../../features/notifications/models/app_notification.dart';
import '../../../features/orders/data/order_repository.dart';
import '../../../features/orders/models/order.dart';
import '../../../features/settings/data/settings_repository.dart';
import '../../../features/settings/models/settings_models.dart';
import '../../../features/tasks/models/task.dart';
import '../../../features/workers/data/workforce_repository.dart';
import '../../../features/workers/models/worker.dart';
import '../../utils/app_clock.dart';
import '../app_exception.dart';
import 'mock_database.dart';

const _calc = FinanceCalculator();

String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

DateTime _withNowTime(DateTime date) {
  final n = AppClock.now();
  return DateTime(date.year, date.month, date.day, n.hour, n.minute);
}

// ── Auth ────────────────────────────────────────────────────────────────────

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this.db);
  final MockDatabase db;

  /// Prefilled credentials from the design's login screen; they sign in as the selected role.
  static const demoPhone = '9876543210';
  static const demoPassword = 'mandi1234';

  @override
  Future<AppUser> login({required String phone, required String password, required UserRole role}) async {
    await db.roundTrip();
    final p = _digits(phone);
    final roleUsers = db.users.where((u) => u.role == role && u.active);
    if (p == demoPhone && password == demoPassword && roleUsers.isNotEmpty) return roleUsers.first;
    final match = db.users.where((u) => _digits(u.phone) == p && u.role == role).toList();
    if (match.isEmpty || match.first.password != password) throw const AuthException();
    if (!match.first.active) throw const AuthException('This account is disabled. Ask the owner to turn it on.');
    return match.first;
  }
}

// ── Orders ──────────────────────────────────────────────────────────────────

class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<List<Order>> fetchOrders() async {
    await db.roundTrip();
    return List.unmodifiable(db.orders);
  }

  @override
  Future<Order> createOrder(NewOrderInput input) async {
    await db.roundTrip();
    final now = AppClock.now();

    var customerId = input.customerId;
    if (customerId == null) {
      customerId = db.nextId('c');
      db.customers.add(Customer(
        id: customerId,
        name: input.customerName,
        area: '',
        phone: input.customerPhone,
        address: input.location,
        since: now.year,
        dueDate: now.add(const Duration(days: 15)),
      ));
    } else {
      final i = db.customers.indexWhere((c) => c.id == customerId);
      if (i >= 0 && db.customers[i].dueDate == null) {
        db.customers[i] = db.customers[i].copyWith(dueDate: now.add(const Duration(days: 15)));
      }
    }

    final order = Order(
      id: '${db.nextOrderNumber++}',
      customerId: customerId,
      customerName: input.customerName,
      items: input.items,
      deliveryAt: input.deliveryAt,
      placedAt: now,
      placedBy: input.placedBy,
      location: input.location,
      notes: input.notes,
    );
    db.orders.insert(0, order);

    // A sale raises what the customer owes. It is not cash.
    db.ledger.add(LedgerEntry(
      id: db.nextId('L'),
      partyId: customerId,
      type: LedgerType.sale,
      date: now,
      amount: order.total,
      title: 'Sale: Order #${order.id}',
      subtitle: input.items.map((i) => i.vegetable).join(', '),
      orderId: order.id,
      isLive: true,
    ));

    db.addNotification(AppNotification(
      id: db.nextId('N'),
      audience: NotificationAudience.staff,
      category: NotificationCategory.orders,
      kind: NotificationKind.upcoming,
      title: 'New order #${order.id}: ${order.customerName}',
      body: '${order.itemsSummary}. Created by ${input.placedBy}.',
      at: now,
      route: '/orders/${order.id}',
    ));
    db.notifyChanged();
    return order;
  }

  @override
  Future<void> setStatus(String orderId, OrderStatus status, {required String by}) async {
    await db.roundTrip();
    final i = db.orders.indexWhere((o) => o.id == orderId);
    if (i < 0) throw const AppException('Order not found');
    final o = db.orders[i];
    final now = AppClock.now();

    switch (status) {
      case OrderStatus.inProgress:
        db.orders[i] = o.copyWith(status: status, startedAt: now);
      case OrderStatus.completed:
        db.orders[i] = o.copyWith(status: status, completedAt: now);
      case OrderStatus.cancelled:
        db.orders[i] = o.copyWith(status: status, cancelledAt: now, cancelledBy: by);
        // Reverse the sale. Payments already received stay in the customer ledger.
        final sale = db.ledger.where((e) => e.orderId == orderId && e.type == LedgerType.sale);
        if (sale.isNotEmpty) {
          db.ledger.add(LedgerEntry(
            id: db.nextId('L'),
            partyId: o.customerId,
            type: LedgerType.cancellation,
            date: now,
            amount: sale.first.amount,
            title: 'Order #$orderId cancelled',
            subtitle: 'Sale reversed',
            orderId: orderId,
            isLive: true,
          ));
        }
        for (final w in o.workerIds) {
          db.addNotification(AppNotification(
            id: db.nextId('N'),
            audience: NotificationAudience.worker,
            category: NotificationCategory.orders,
            kind: NotificationKind.alert,
            title: 'Order #$orderId was cancelled',
            body: 'Your task for ${o.customerName} is no longer needed.',
            at: now,
            workerId: w,
          ));
        }
      case OrderStatus.pending:
        db.orders[i] = o.copyWith(status: status);
    }

    if (status != OrderStatus.pending) {
      db.addNotification(AppNotification(
        id: db.nextId('N'),
        audience: NotificationAudience.staff,
        category: NotificationCategory.orders,
        kind: status == OrderStatus.cancelled ? NotificationKind.alert : NotificationKind.statusChange,
        title: 'Order #$orderId is now ${status.label}',
        body: '${o.customerName} · updated by $by.',
        at: now,
        route: '/orders/$orderId',
      ));
    }
    db.notifyChanged();
  }
}

// ── Finance ─────────────────────────────────────────────────────────────────

class MockFinanceRepository implements FinanceRepository {
  MockFinanceRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<List<Customer>> fetchCustomers() async {
    await db.roundTrip();
    return List.unmodifiable(db.customers);
  }

  @override
  Future<List<Supplier>> fetchSuppliers() async {
    await db.roundTrip();
    return List.unmodifiable(db.suppliers);
  }

  @override
  Future<List<LedgerEntry>> fetchLedger() async {
    await db.roundTrip();
    return List.unmodifiable(db.ledger);
  }

  @override
  Future<List<Expense>> fetchExpenses() async {
    await db.roundTrip();
    return List.unmodifiable(db.expenses);
  }

  @override
  Future<Map<DashboardPeriod, PeriodSummary>> fetchPeriodBaselines() async {
    await db.roundTrip();
    return db.periodBaselines;
  }

  @override
  Future<Map<String, int>> fetchExpenseCategoryBaseline() async {
    await db.roundTrip();
    return Map.unmodifiable(db.expenseCategoryBaseline);
  }

  @override
  Future<void> recordCustomerPayment({
    required String customerId,
    required int amount,
    required PayMethod method,
    required DateTime date,
    String? reference,
  }) async {
    await db.roundTrip();
    final customer = db.customers.firstWhere((c) => c.id == customerId, orElse: () => throw const AppException('Customer not found'));
    final due = _calc.balance(customer.openingBalance, db.ledger.where((e) => e.partyId == customerId));
    final error = _calc.validatePayment(due, amount);
    if (error != null) throw AppException(error);

    // Partial payments are applied to the customer's oldest open orders first.
    final applied = _calc.allocateToOrders(db.orders.where((o) => o.customerId == customerId), amount);
    applied.forEach((orderId, rupees) {
      final i = db.orders.indexWhere((o) => o.id == orderId);
      db.orders[i] = db.orders[i].copyWith(paidAmount: db.orders[i].paidAmount + rupees);
    });
    final related = applied.isEmpty ? 'Old balance' : 'Order ${applied.keys.map((k) => '#$k').join(', ')}';

    db.ledger.add(LedgerEntry(
      id: db.nextId('L'),
      partyId: customerId,
      type: LedgerType.payment,
      date: _withNowTime(date),
      amount: amount,
      title: 'Payment received',
      subtitle: related,
      method: method,
      reference: reference,
      isLive: true,
    ));
    db.notifyChanged();
  }

  @override
  Future<void> paySupplier({
    required String supplierId,
    required int amount,
    required PayMethod method,
    required DateTime date,
    String? note,
  }) async {
    await db.roundTrip();
    final s = db.suppliers.firstWhere((s) => s.id == supplierId, orElse: () => throw const AppException('Supplier not found'));
    final owed = _calc.balance(s.openingBalance, db.ledger.where((e) => e.partyId == supplierId));
    final error = _calc.validatePayment(owed, amount, over: 'Amount is more than you owe this supplier');
    if (error != null) throw AppException(error);
    db.ledger.add(LedgerEntry(
      id: db.nextId('L'),
      partyId: supplierId,
      type: LedgerType.supplierPayment,
      date: _withNowTime(date),
      amount: amount,
      title: 'Payment made',
      subtitle: (note == null || note.trim().isEmpty) ? 'Supplier payment' : note.trim(),
      method: method,
      isLive: true,
    ));
    db.notifyChanged();
  }

  @override
  Future<void> addExpense({
    required String title,
    required int amount,
    required ExpenseCategory category,
    required PayMethod method,
    required DateTime date,
  }) async {
    await db.roundTrip();
    if (amount <= 0) throw const AppException('Please enter the amount');
    db.expenses.insert(
      0,
      Expense(
        id: db.nextId('X'),
        title: title,
        category: category,
        method: method.label,
        date: _withNowTime(date),
        amount: amount,
        isLive: true,
      ),
    );
    db.notifyChanged();
  }
}

// ── Workers and tasks ───────────────────────────────────────────────────────

class MockWorkforceRepository implements WorkforceRepository {
  MockWorkforceRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<List<Worker>> fetchWorkers() async {
    await db.roundTrip();
    return List.unmodifiable(db.workers);
  }

  @override
  Future<Worker> saveWorker(Worker worker) async {
    await db.roundTrip();
    if (worker.id.isEmpty) {
      final saved = Worker(
        id: db.nextId('w'),
        name: worker.name,
        phone: worker.phone,
        role: worker.role,
        canLogin: worker.canLogin,
        onDuty: worker.onDuty,
      );
      db.workers.add(saved);
      db.notifyChanged();
      return saved;
    }
    final i = db.workers.indexWhere((w) => w.id == worker.id);
    if (i < 0) throw const AppException('Worker not found');
    db.workers[i] = worker;
    db.notifyChanged();
    return worker;
  }

  @override
  Future<void> removeWorker(String workerId) async {
    await db.roundTrip();
    final today = AppClock.today();
    final open = db.tasks.where((t) => t.workerIds.contains(workerId) && t.progress < 100).where((t) {
      final d = DateTime(t.dueAt.year, t.dueAt.month, t.dueAt.day);
      return !d.isAfter(today);
    }).length;
    if (open > 0) {
      throw AppException('This worker still has $open open task${open == 1 ? '' : 's'} today. Give them to another worker first.');
    }
    db.workers.removeWhere((w) => w.id == workerId);
    db.notifyChanged();
  }

  @override
  Future<List<WorkTask>> fetchTasks() async {
    await db.roundTrip();
    return List.unmodifiable(db.tasks);
  }

  @override
  Future<WorkTask> createTask(NewTaskInput input) async {
    await db.roundTrip();
    final oi = db.orders.indexWhere((o) => o.id == input.orderId);
    if (oi < 0) throw const AppException('Order not found');
    final order = db.orders[oi];
    final names = order.items.map((i) => i.vegetable).take(3).join(', ');
    final task = WorkTask(
      id: db.nextId('T'),
      title: '${input.type.verb} $names',
      type: input.type,
      workerIds: input.workerIds,
      dueAt: input.dueAt,
      orderId: order.id,
      customerName: order.customerName,
      priority: input.priority,
      instructions: input.instructions,
      assignedBy: input.assignedBy,
    );
    db.tasks.insert(0, task);

    final merged = {...order.workerIds, ...input.workerIds}.toList();
    db.orders[oi] = order.copyWith(workerIds: merged, assignedAt: AppClock.now());

    final now = AppClock.now();
    for (final w in input.workerIds) {
      db.addNotification(AppNotification(
        id: db.nextId('N'),
        audience: NotificationAudience.worker,
        category: NotificationCategory.orders,
        kind: NotificationKind.assignment,
        title: 'New task: ${task.title}',
        body: 'Assigned by ${input.assignedBy} for order #${order.id}.',
        at: now,
        route: '/my-tasks/${task.id}',
        workerId: w,
      ));
    }
    db.notifyChanged();
    return task;
  }

  @override
  Future<void> updateTaskProgress(String taskId, int progress) async {
    await db.roundTrip();
    final i = db.tasks.indexWhere((t) => t.id == taskId);
    if (i < 0) throw const AppException('Task not found');
    final t = db.tasks[i];
    db.tasks[i] = t.copyWith(progress: progress.clamp(0, 100), completedAt: progress >= 100 ? AppClock.now() : null);
    if (progress >= 100) {
      db.addNotification(AppNotification(
        id: db.nextId('N'),
        audience: NotificationAudience.staff,
        category: NotificationCategory.orders,
        kind: NotificationKind.done,
        title: 'Task completed: ${t.title}',
        body: t.orderId == null ? 'Marked done by a worker.' : 'Order #${t.orderId} · marked done by a worker.',
        at: AppClock.now(),
        route: '/tasks',
      ));
    }
    db.notifyChanged();
  }
}

// ── Notifications ───────────────────────────────────────────────────────────

class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<List<AppNotification>> fetchNotifications() async {
    await db.roundTrip();
    return List.unmodifiable(db.notifications);
  }

  @override
  Future<void> markAllRead(NotificationAudience audience, {String? workerId}) async {
    await db.roundTrip();
    for (var i = 0; i < db.notifications.length; i++) {
      final n = db.notifications[i];
      if (n.audience == audience && (workerId == null || n.workerId == workerId)) {
        db.notifications[i] = n.copyWith(read: true);
      }
    }
    db.notifyChanged();
  }
}

// ── Settings ────────────────────────────────────────────────────────────────

class MockSettingsRepository implements SettingsRepository {
  MockSettingsRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<BusinessProfile> fetchProfile() async {
    await db.roundTrip();
    return db.profile;
  }

  @override
  Future<void> saveProfile(BusinessProfile profile) async {
    await db.roundTrip();
    db.profile = profile;
    db.notifyChanged();
  }

  @override
  Future<List<AppUser>> fetchUsers() async {
    await db.roundTrip();
    return List.unmodifiable(db.users);
  }

  @override
  Future<void> saveUser(AppUser user) async {
    await db.roundTrip();
    final phone = _digits(user.phone);
    final clash = db.users.any((u) => u.id != user.id && _digits(u.phone) == phone);
    if (clash) throw const AppException('Another user already uses this mobile number');
    if (user.id.isEmpty) {
      if (db.users.length >= 20) throw const AppException('Version 1 supports up to 20 users');
      db.users.add(AppUser(
        id: db.nextId('u'),
        name: user.name,
        phone: user.phone,
        role: user.role,
        active: user.active,
        password: user.password,
      ));
    } else {
      final i = db.users.indexWhere((u) => u.id == user.id);
      if (i < 0) throw const AppException('User not found');
      db.users[i] = user;
    }
    db.notifyChanged();
  }

  @override
  Future<RolePermissions> fetchPermissions() async {
    await db.roundTrip();
    return db.permissions;
  }

  @override
  Future<void> savePermissions(RolePermissions permissions) async {
    await db.roundTrip();
    db.permissions = permissions;
    db.notifyChanged();
  }

  @override
  Future<NotificationPrefs> fetchPrefs() async {
    await db.roundTrip();
    return db.prefs;
  }

  @override
  Future<void> savePrefs(NotificationPrefs prefs) async {
    await db.roundTrip();
    db.prefs = prefs;
  }

  @override
  Future<List<BackupRecord>> fetchBackups() async {
    await db.roundTrip();
    return List.unmodifiable(db.backups);
  }

  @override
  Future<BackupRecord> runBackup() async {
    await Future<void>.delayed(db.latency == Duration.zero ? Duration.zero : const Duration(milliseconds: 2200));
    if (db.offline) throw const NetworkException('No internet. Backup will retry automatically.');
    final r = BackupRecord(at: AppClock.now(), note: 'Manual', outcome: BackupOutcome.success);
    db.backups.insert(0, r);
    db.notifyChanged();
    return r;
  }
}
