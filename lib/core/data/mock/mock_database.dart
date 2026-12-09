import 'dart:async';

import '../../../features/auth/models/app_user.dart';
import '../../../features/auth/models/role_permissions.dart';
import '../../../features/finance/models/expense.dart';
import '../../../features/finance/models/ledger_entry.dart';
import '../../../features/finance/models/money_transaction.dart';
import '../../../features/finance/models/party.dart';
import '../../../features/notifications/models/app_notification.dart';
import '../../../features/orders/models/order.dart';
import '../../../features/settings/models/settings_models.dart';
import '../../../features/tasks/models/task.dart';
import '../../../features/workers/models/worker.dart';
import '../app_exception.dart';

/// In-memory stand-in for the FastAPI backend. All mock repositories share one
/// instance so a payment recorded in Finance is visible in Orders, Dashboard, etc.
class MockDatabase {
  MockDatabase({this.latency = const Duration(milliseconds: 450)}) {
    _seed();
  }

  /// Simulated network delay. Use [Duration.zero] in tests.
  Duration latency;

  /// When true every call fails with [NetworkException] (to show error states).
  bool offline = false;

  final _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;
  void notifyChanged() => _changes.add(null);

  /// Simulates a round-trip.
  Future<void> roundTrip() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (offline) throw const NetworkException();
  }

  int _seq = 1000;
  String nextId(String prefix) => '$prefix${_seq++}';

  // ── Tables ────────────────────────────────────────────────────────────────
  final List<AppUser> users = [];
  RolePermissions permissions = RolePermissions.defaults();
  BusinessProfile profile = const BusinessProfile(name: 'JVR Agan Vegetables', ownerName: 'Rajendran S');
  NotificationPrefs prefs = NotificationPrefs.defaults();
  final List<BackupRecord> backups = [];

  final List<Customer> customers = [];
  final List<Supplier> suppliers = [];
  final List<LedgerEntry> ledger = [];
  final List<Expense> expenses = [];
  final List<Order> orders = [];
  final List<Worker> workers = [];
  final List<WorkTask> tasks = [];
  final List<AppNotification> notifications = [];

  int nextOrderNumber = 2489;

  /// Dashboard aggregates before anything is recorded in the session.
  final Map<DashboardPeriod, PeriodSummary> periodBaselines = const {
    DashboardPeriod.daily: PeriodSummary(sales: 486500, collected: 312000, expenses: 28650),
    DashboardPeriod.weekly: PeriodSummary(sales: 3142800, collected: 2618500, expenses: 184200),
    DashboardPeriod.monthly: PeriodSummary(sales: 12864300, collected: 11430000, expenses: 792500),
  };

  final Map<String, int> expenseCategoryBaseline = {
    'Labour and wages': 260000,
    'Transport and loading': 185000,
    'Fuel (diesel)': 120500,
    'Shop rent': 100000,
    'Market committee fee': 64000,
    'Other': 63000,
  };

  // ── Seed data (anchored on Tue 8 Dec 2026, 10:45 AM, as in the design) ───
  static DateTime _d(int day, [int h = 0, int m = 0]) => DateTime(2026, 12, day, h, m);
  static DateTime _nov(int day) => DateTime(2026, 11, day);

  void _seed() {
    _seedUsers();
    _seedParties();
    _seedLedger();
    _seedExpenses();
    _seedWorkers();
    _seedOrders();
    _seedTasks();
    _seedNotifications();
    backups
      ..add(BackupRecord(at: _d(8, 2), note: 'Automatic', outcome: BackupOutcome.success))
      ..add(BackupRecord(at: _d(7, 2), note: 'Automatic', outcome: BackupOutcome.success))
      ..add(BackupRecord(at: _d(6, 2), note: 'No internet. Retried at 6:10 AM', outcome: BackupOutcome.retried));
  }

  void _seedUsers() {
    users.addAll(const [
      AppUser(id: 'u1', name: 'Rajendran S', phone: '98400 10001', role: UserRole.owner),
      AppUser(id: 'u2', name: 'Suresh Kumar', phone: '98400 20002', role: UserRole.manager),
      AppUser(id: 'u3', name: 'Meena R', phone: '98400 20003', role: UserRole.manager),
      AppUser(id: 'u4', name: 'Murugan', phone: '98402 61175', role: UserRole.worker, workerId: 'w1'),
      AppUser(id: 'u5', name: 'Selvi', phone: '98402 61176', role: UserRole.worker, workerId: 'w2'),
      AppUser(id: 'u6', name: 'Karthik', phone: '98402 61177', role: UserRole.worker, workerId: 'w3'),
      AppUser(id: 'u7', name: 'Pandian', phone: '98402 61178', role: UserRole.worker, workerId: 'w4'),
      AppUser(id: 'u8', name: 'Dinesh', phone: '98402 61179', role: UserRole.worker, active: false, workerId: 'w6'),
    ]);
  }

  void _seedParties() {
    customers.addAll([
      Customer(id: 'c1', name: 'Sri Murugan Stores', area: 'Anna Nagar West', phone: '98410 55621', since: 2019,
          address: 'Shop 14, 2nd Avenue, Anna Nagar West', dueDate: _nov(20), openingBalance: 270000),
      Customer(id: 'c2', name: 'Anbu Mess', area: 'Guindy', phone: '98840 11452', since: 2020,
          address: 'Anbu Mess, Guindy Industrial Estate', dueDate: _nov(29), openingBalance: 127400),
      Customer(id: 'c3', name: 'Fresh Basket Supermarket', area: 'Adyar', phone: '99400 22100', since: 2021,
          address: 'Fresh Basket, Lattice Bridge Road, Adyar', dueDate: _d(13), openingBalance: 216300),
      Customer(id: 'c4', name: 'Rajam Wedding Caterers', area: 'T. Nagar', phone: '98410 77302', since: 2020,
          address: 'Rajam Mahal, Burkit Road, T. Nagar', dueDate: _d(11), openingBalance: 148200),
      Customer(id: 'c5', name: 'Kumar Retail Mart', area: 'Velachery', phone: '99620 34508', since: 2022,
          address: 'Kumar Retail Mart, Velachery Main Road', dueDate: _d(14), openingBalance: 121500),
      Customer(id: 'c6', name: 'Priya Hotel', area: 'T. Nagar', phone: '98410 22817', since: 2018,
          address: 'Priya Hotel, South Usman Road, T. Nagar', dueDate: _d(10), openingBalance: 74200),
      Customer(id: 'c7', name: 'Selvam Caterers', area: 'Saidapet', phone: '98400 66012', since: 2021,
          address: 'Selvam Caterers, Saidapet Market', dueDate: _d(16), openingBalance: 67500),
      Customer(id: 'c8', name: 'Lakshmi Vegetables', area: 'Mylapore', phone: '98410 90017', since: 2022,
          address: 'Lakshmi Vegetables, Mylapore Tank Street', dueDate: null, openingBalance: 60000),
      Customer(id: 'c9', name: 'Ganesh Traders', area: 'Koyambedu', phone: '98840 45019', since: 2017,
          address: 'Ganesh Traders, Koyambedu Market, Shop 42', dueDate: null, openingBalance: 85000),
    ]);
    suppliers.addAll([
      Supplier(id: 's1', name: 'Ravi Farms', village: 'Hosur', phone: '94430 78120', products: 'Tomato, beans',
          dueDate: _d(10), openingBalance: 100000),
      Supplier(id: 's2', name: 'Muthu Agro', village: 'Ooty', phone: '94430 21876', products: 'Carrot, beans',
          dueDate: _d(4), openingBalance: 86400),
      Supplier(id: 's3', name: 'Krishnagiri Growers', village: 'Krishnagiri', phone: '94430 55120', products: 'Tomato',
          dueDate: _d(13), openingBalance: 112000),
      Supplier(id: 's4', name: 'Palani Tomato Agents', village: 'Palani', phone: '94430 90233', products: 'Tomato',
          dueDate: _d(14), openingBalance: 48000),
      Supplier(id: 's5', name: 'Salem Onion Traders', village: 'Salem', phone: '94430 33871', products: 'Onion',
          dueDate: _d(17), openingBalance: 32000),
    ]);
  }

  int _e = 0;
  LedgerEntry _entry(String party, LedgerType type, DateTime date, int amount, String title,
      {String sub = '', PayMethod? method, String? orderId}) {
    return LedgerEntry(
      id: 'L${_e++}',
      partyId: party,
      type: type,
      date: date,
      amount: amount,
      title: title,
      subtitle: sub,
      method: method,
      orderId: orderId,
    );
  }

  void _seedLedger() {
    ledger.addAll([
      // Sri Murugan Stores: balance Rs 2,22,600
      _entry('c1', LedgerType.sale, _d(3, 17), 80000, 'Sale: Order #2466', sub: 'Onion, Carrot', orderId: '2466'),
      _entry('c1', LedgerType.payment, _d(4, 12), 50000, 'Payment received', sub: 'Old balance', method: PayMethod.cash),
      _entry('c1', LedgerType.sale, _d(7, 17, 10), 42600, 'Sale: Order #2481', sub: 'Tomato, Onion, Potato', orderId: '2481'),
      _entry('c1', LedgerType.payment, _d(8, 10, 42), 120000, 'Payment received', sub: 'Order #2481', method: PayMethod.upi),
      // Other customers: their most recent payment
      _entry('c2', LedgerType.payment, _d(8, 7, 10), 15000, 'Payment received', sub: 'Old balance', method: PayMethod.cash),
      _entry('c3', LedgerType.payment, _d(8, 8, 5), 32000, 'Payment received', sub: 'Order #2479', method: PayMethod.cash),
      _entry('c4', LedgerType.payment, _d(2, 15), 40000, 'Payment received', sub: 'Old balance', method: PayMethod.cash),
      _entry('c5', LedgerType.payment, _d(5, 11), 25000, 'Payment received', sub: 'Old balance', method: PayMethod.upi),
      _entry('c6', LedgerType.payment, _d(1, 16), 10000, 'Payment received', sub: 'Old balance', method: PayMethod.cash),
      _entry('c7', LedgerType.payment, _d(7, 18, 40), 10500, 'Payment received', sub: 'Order #2478', method: PayMethod.cash),
      _entry('c8', LedgerType.payment, _d(8, 6, 30), 60000, 'Payment received', sub: 'Old balance', method: PayMethod.upi),
      _entry('c9', LedgerType.payment, _d(8, 6), 85000, 'Payment received', sub: 'Order #2470', method: PayMethod.bank),
      // Ravi Farms: balance Rs 1,28,000, bought Rs 4,36,000 this month
      _entry('s1', LedgerType.purchase, _d(1, 9), 300000, 'Purchase: 3,000 kg Tomato', sub: '₹100 per kg'),
      _entry('s1', LedgerType.supplierPayment, _d(2, 14), 300000, 'Payment made', sub: 'Purchase 1 Dec', method: PayMethod.bank),
      _entry('s1', LedgerType.purchase, _d(4, 9), 72000, 'Purchase: 800 kg Beans', sub: '₹90 per kg'),
      _entry('s1', LedgerType.supplierPayment, _d(5, 12), 40000, 'Payment made', sub: 'Purchase 4 Dec', method: PayMethod.cash),
      _entry('s1', LedgerType.purchase, _d(7, 9), 64000, 'Purchase: 2,000 kg Tomato', sub: '₹32 per kg'),
      _entry('s1', LedgerType.supplierPayment, _d(8, 9, 15), 68000, 'Payment made', sub: 'Purchase 7 Dec', method: PayMethod.bank),
      _entry('s3', LedgerType.supplierPayment, _d(8, 7, 40), 38000, 'Payment made', sub: 'Purchase 6 Dec', method: PayMethod.upi),
    ]);
  }

  int _x = 0;
  Expense _exp(String title, ExpenseCategory c, String method, DateTime at, int amount) =>
      Expense(id: 'X${_x++}', title: title, category: c, method: method, date: at, amount: amount);

  void _seedExpenses() {
    expenses.addAll([
      _exp('Tempo hire, Koyambedu to Guindy', ExpenseCategory.transport, 'Cash', _d(8, 6, 45), 8000),
      _exp('Loading wages (4 workers)', ExpenseCategory.labour, 'Cash', _d(8, 6, 15), 6800),
      _exp('Diesel for tempo', ExpenseCategory.fuel, 'Cash', _d(8, 8, 30), 4500),
      _exp('Market committee fee', ExpenseCategory.marketFee, 'UPI', _d(8, 9, 40), 3200),
      _exp('Electricity bill, cold room', ExpenseCategory.utilities, 'Bank', _d(8, 9, 5), 3050),
      _exp('Packing sacks and rope', ExpenseCategory.packing, 'Cash', _d(8, 7), 2150),
      _exp('Tea and snacks for workers', ExpenseCategory.other, 'Cash', _d(8, 10), 950),
    ]);
  }

  void _seedWorkers() {
    workers.addAll([
      const Worker(id: 'w1', name: 'Murugan', phone: '98402 61175', role: WorkRole.loader),
      const Worker(id: 'w2', name: 'Selvi', phone: '98402 61176', role: WorkRole.sorter),
      const Worker(id: 'w3', name: 'Karthik', phone: '98402 61177', role: WorkRole.weigher),
      const Worker(id: 'w4', name: 'Pandian', phone: '98402 61178', role: WorkRole.driver),
      const Worker(id: 'w5', name: 'Anitha', phone: '98402 61180', role: WorkRole.packer, canLogin: false),
      Worker(id: 'w6', name: 'Dinesh', phone: '98402 61179', role: WorkRole.loader, onDuty: false, backOn: _d(10)),
    ]);
  }

  Order _order(
    String id,
    String customerId,
    List<OrderItem> items,
    DateTime deliveryAt,
    DateTime placedAt, {
    OrderStatus status = OrderStatus.pending,
    int paid = 0,
    List<String> workers = const [],
    String by = 'Suresh Kumar',
    String notes = '',
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? cancelledAt,
  }) {
    final c = customers.firstWhere((c) => c.id == customerId);
    return Order(
      id: id,
      customerId: customerId,
      customerName: c.name,
      items: items,
      deliveryAt: deliveryAt,
      placedAt: placedAt,
      placedBy: by,
      location: c.address,
      notes: notes,
      status: status,
      paidAmount: paid,
      workerIds: workers,
      assignedAt: workers.isEmpty ? null : placedAt.add(const Duration(minutes: 20)),
      startedAt: startedAt,
      completedAt: completedAt,
      cancelledAt: cancelledAt,
      cancelledBy: cancelledAt == null ? null : 'Rajendran S',
    );
  }

  void _seedOrders() {
    OrderItem i(String v, double q, String u, int r) => OrderItem(vegetable: v, quantity: q, unit: u, rate: r);
    orders.addAll([
      _order('2481', 'c1', [i('Tomato', 600, 'kg', 32), i('Onion', 450, 'kg', 30), i('Potato', 300, 'kg', 33)],
          _d(8, 16), _d(7, 17, 10), paid: 20000, workers: ['w1', 'w4']),
      _order('2480', 'c2', [i('Potato', 100, 'kg', 40), i('Carrot', 40, 'kg', 145)], _d(8, 14), _d(7, 16), workers: ['w5']),
      _order('2479', 'c3', [i('Beans', 60, 'kg', 100), i('Cabbage', 8, 'bag', 1775), i('Cauliflower', 40, 'piece', 450)],
          _d(8, 11, 30), _d(6, 15),
          status: OrderStatus.inProgress, paid: 20000, workers: ['w3'], startedAt: _d(8, 11, 5)),
      _order('2477', 'c5', [i('Brinjal', 80, 'kg', 60), i('Ladies finger', 60, 'kg', 135)], _d(8, 12), _d(6, 10),
          status: OrderStatus.inProgress, workers: ['w3'], startedAt: _d(8, 9)),
      _order('2478', 'c7', [i('Onion', 300, 'kg', 35)], _d(7, 18, 40), _d(6, 9),
          status: OrderStatus.completed, paid: 10500, workers: ['w1'], completedAt: _d(7, 18, 40)),
      _order('2476', 'c8', [i('Coriander', 50, 'bunch', 20), i('Green chilli', 20, 'kg', 160)], _d(7, 10), _d(5, 11),
          status: OrderStatus.cancelled, cancelledAt: _d(6, 15)),
      _order('2475', 'c2', [i('Onion', 200, 'kg', 34), i('Tomato', 100, 'kg', 30)], _d(5, 9), _d(4, 16),
          status: OrderStatus.completed, paid: 9800, completedAt: _d(5, 9)),
      _order('2474', 'c6', [i('Potato', 120, 'kg', 36), i('Carrot', 40, 'kg', 80)], _d(4, 8), _d(3, 17),
          status: OrderStatus.completed, paid: 7520, completedAt: _d(4, 8)),
      _order('2473', 'c5', [i('Tomato', 150, 'kg', 31)], _d(3, 7), _d(2, 17),
          status: OrderStatus.completed, paid: 4650, completedAt: _d(3, 7)),
      // Upcoming orders
      _order('2483', 'c7', [i('Onion', 250, 'kg', 35)], _d(9, 6), _d(7, 16), workers: ['w1', 'w3']),
      _order('2482', 'c3', [i('Cabbage', 10, 'bag', 1600), i('Carrot', 60, 'kg', 90)], _d(10, 9), _d(6, 14), workers: ['w2']),
      _order('2487', 'c5', [i('Tomato', 80, 'kg', 32)], _d(10, 11), _d(8, 9)),
      _order('2486', 'c6', [i('Drumstick', 30, 'kg', 80), i('Carrot', 50, 'kg', 80)], _d(12, 5, 30), _d(8, 8, 30)),
      _order('2484', 'c1', [i('Tomato', 500, 'kg', 32), i('Onion', 400, 'kg', 38)], _d(13, 5), _d(8, 9),
          notes: 'Temple festival order.', by: 'Suresh'),
      _order('2485', 'c4', [i('Potato', 600, 'kg', 41), i('Onion', 500, 'kg', 44), i('Beans', 120, 'kg', 100)],
          _d(13, 4, 30), _d(4, 15), workers: ['w1', 'w2', 'w3']),
      _order('2488', 'c2', [i('Brinjal', 40, 'kg', 60), i('Ladies finger', 30, 'kg', 90)], _d(13, 7), _d(8, 10)),
    ]);
  }

  int _t = 0;
  WorkTask _task(
    String title,
    TaskType type,
    List<String> workerIds,
    DateTime due,
    int progress, {
    String? orderId,
    String customer = '',
    String instructions = '',
    String? subtitle,
    TaskPriority priority = TaskPriority.normal,
  }) =>
      WorkTask(
        id: 'T${_t++}',
        title: title,
        type: type,
        workerIds: workerIds,
        dueAt: due,
        progress: progress,
        orderId: orderId,
        customerName: customer,
        instructions: instructions,
        subtitle: subtitle,
        priority: priority,
        completedAt: progress >= 100 ? due : null,
      );

  void _seedTasks() {
    tasks.addAll([
      _task('Load Tomato, Onion, Potato', TaskType.loading, ['w1', 'w3'], _d(8, 14, 30), 60,
          orderId: '2481', customer: 'Sri Murugan Stores', instructions: 'Put tomatoes on top. Tempo is at Gate 3.'),
      _task('Sort tomatoes (Krishnagiri load)', TaskType.sorting, ['w2'], _d(8, 13), 45,
          orderId: '2481', customer: 'Sri Murugan Stores'),
      _task('Deliver crates to Fresh Basket', TaskType.delivery, ['w4'], _d(8, 11, 30), 0,
          orderId: '2479', customer: 'Fresh Basket Supermarket'),
      _task('Pack carry bags', TaskType.packing, ['w5'], _d(8, 14), 0, orderId: '2480', customer: 'Anbu Mess'),
      _task('Grade and weigh beans', TaskType.weighing, ['w2'], _d(8, 9), 100,
          orderId: '2479', customer: 'Fresh Basket Supermarket'),
      _task('Unload Ooty carrot lorry', TaskType.loading, ['w3'], _d(8, 6, 30), 100,
          orderId: '2477', customer: 'Kumar Retail Mart'),
      _task('Load crates for #2480', TaskType.loading, ['w1'], _d(8, 15, 30), 0, orderId: '2480', customer: 'Anbu Mess'),
      _task('Unload Salem onion lorry', TaskType.loading, ['w1'], _d(8, 7, 40), 100,
          customer: 'Salem Onion Traders', subtitle: 'Incoming stock · Salem Onion Traders'),
      _task('Load for order #2484', TaskType.loading, ['w1'], _d(13, 4), 0, orderId: '2484', customer: 'Sri Murugan Stores'),
      _task('Load for order #2485', TaskType.loading, ['w1'], _d(13, 4, 30), 0, orderId: '2485', customer: 'Rajam Wedding Caterers'),
    ]);
  }

  int _n = 0;
  AppNotification _note(
    NotificationAudience audience,
    NotificationCategory category,
    NotificationKind kind,
    String title,
    String body,
    DateTime at, {
    bool read = false,
    String? route,
    String? workerId,
  }) =>
      AppNotification(
          id: 'N${_n++}',
          audience: audience,
          category: category,
          kind: kind,
          title: title,
          body: body,
          at: at,
          read: read,
          route: route,
          workerId: workerId);

  void _seedNotifications() {
    const staff = NotificationAudience.staff;
    const worker = NotificationAudience.worker;
    notifications.addAll([
      _note(staff, NotificationCategory.orders, NotificationKind.upcoming, 'Order #2486 has no workers',
          'Delivery Sat, 12 Dec, 5:30 AM. Assign workers now.', _d(8, 10, 35), route: '/tasks/assign'),
      _note(staff, NotificationCategory.orders, NotificationKind.assignment, 'New assignment: Order #2481',
          'Murugan and Karthik were assigned to loading.', _d(8, 10, 20), route: '/orders/2481'),
      _note(staff, NotificationCategory.payments, NotificationKind.paymentDue, 'Payment reminder: Anbu Mess',
          '₹1,12,400 is overdue by 9 days.', _d(8, 9, 45), route: '/finance/receivables/c2'),
      _note(staff, NotificationCategory.orders, NotificationKind.statusChange, 'Order #2479 is now In Progress',
          'Karthik started weighing at 11:05 AM.', _d(8, 8, 45), read: true, route: '/orders/2479'),
      _note(staff, NotificationCategory.payments, NotificationKind.supplierDue, 'Supplier due: Ravi Farms',
          '₹1,28,000 is due in 2 days.', _d(8, 7, 45), read: true, route: '/finance/payables/s1'),
      _note(staff, NotificationCategory.updates, NotificationKind.backup, 'Daily backup completed',
          'All data was saved safely at 2:00 AM.', _d(8, 2), read: true),
      _note(worker, NotificationCategory.orders, NotificationKind.assignment, 'New task: Load crates for #2480',
          'Assigned by Suresh. Finish by 3:30 PM.', _d(8, 10, 30), route: '/my-tasks', workerId: 'w1'),
      _note(worker, NotificationCategory.orders, NotificationKind.alert, 'Order #2481 delivery time moved',
          'Now 4:00 PM, so load by 2:30 PM.', _d(8, 9, 45), route: '/my-tasks', workerId: 'w1'),
      _note(worker, NotificationCategory.orders, NotificationKind.upcoming, 'Upcoming: Sunday, 13 Dec',
          '2 loading tasks from 4:00 AM.', _d(8, 8), read: true, workerId: 'w1'),
      _note(worker, NotificationCategory.orders, NotificationKind.done, 'Task completed',
          'Unload Salem onion lorry was marked done.', _d(8, 7, 40), read: true, workerId: 'w1'),
    ]);
  }

  /// Adds a notification at the top of the inbox.
  void addNotification(AppNotification n) => notifications.insert(0, n);
}
