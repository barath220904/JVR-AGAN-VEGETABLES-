import 'dart:async';

import '../../../features/finance/models/finance_models.dart';
import '../../../features/orders/models/order.dart';
import '../../../features/settings/models/settings_models.dart';
import '../../../features/workers/models/worker.dart';
import '../../utils/app_clock.dart';
import '../app_exception.dart';

/// In-memory stand-in for the server, seeded with the data shown in the design.
class MockDatabase {
  MockDatabase({this.latency = const Duration(milliseconds: 350)});

  /// Pretend network delay, set to zero in tests.
  final Duration latency;

  /// Developer switch: every call fails with [NetworkException].
  bool offline = false;

  /// Fires after any change so providers reload.
  final _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;
  /// Announces a change.
  void notify() => _changes.add(null);

  /// Wraps every mock call: waits, fails when offline, then does the work.
  Future<T> run<T>(T Function() body) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (offline) throw const NetworkException();
    return body();
  }

  /// Sample owner password.
  static const defaultPassword = 'mandi1234';

  /// PIN of the demo workers and managers.
  static const defaultPin = '1234';
  static const ownerPhone = '9876543210';

  /// Password per 10 digit phone number, for accounts that chose their own.
  final passwords = <String, String>{};

  /// Phone numbers whose PIN was cleared or never chosen.
  final noPin = <String>{};

  BusinessProfile profile = const BusinessProfile(name: 'JVR Agan Vegetables', ownerName: 'Rajendran S');

  final workers = <Worker>[
    const Worker(id: 'm1', name: 'Suresh K', phone: '98402 33445', isManager: true),
    const Worker(id: 'w1', name: 'Murugan', phone: '98402 61175'),
    const Worker(id: 'w2', name: 'Selvi', phone: '99444 55210', role: WorkRole.sorter),
    const Worker(id: 'w3', name: 'Karthik', phone: '98412 77031', role: WorkRole.weigher),
    const Worker(id: 'w4', name: 'Pandian', phone: '97890 14422'),
    const Worker(id: 'w5', name: 'Anitha', phone: '96000 38117', role: WorkRole.packer),
    const Worker(id: 'w6', name: 'Dinesh', phone: '95511 20894', role: WorkRole.driver, onDuty: false),
  ];

  final stores = <Store>[
    const Store(id: 's1', name: 'Sri Murugan Stores', phone: '98410 55621'),
    const Store(id: 's2', name: 'Anbu Mess', phone: '98411 20987'),
    const Store(id: 's3', name: 'Kumar Retail Mart', phone: '98840 66310'),
    const Store(id: 's4', name: 'Fresh Basket', phone: '99520 41877'),
    const Store(id: 's5', name: 'Selvam Caterers', phone: '98650 30254'),
    const Store(id: 's6', name: 'Priya Hotel', phone: '97100 85496'),
  ];

  /// Sample orders, dated relative to today.
  late final List<Order> orders = _seedOrders();

  /// Creates the sample orders. packDay counts days from today.
  List<Order> _seedOrders() {
    final today = AppClock.today();
    DateTime day(int offset) => DateTime(today.year, today.month, today.day + offset);

    Order order(String no, String store, int packDay, int hour, int minute, List<(String, double, String?, bool)> lines,
        {int placedDay = 0}) {
      final placed = day(placedDay);
      return Order(
        id: no,
        storeName: store,
        packDate: day(packDay),
        placedAt: DateTime(placed.year, placed.month, placed.day, hour, minute),
        items: [
          for (var i = 0; i < lines.length; i++)
            OrderItem(id: '$no-$i', vegetable: lines[i].$1, kg: lines[i].$2, workerId: lines[i].$3, packed: lines[i].$4),
        ],
      );
    }

    return [
      order('2481', 'Sri Murugan Stores', 0, 9, 10, [('Tomato', 100, 'w1', true), ('Onion', 50, 'w2', false)]),
      order('2480', 'Anbu Mess', 0, 8, 40, [('Potato', 40, 'w5', true), ('Carrot', 20, 'w5', true)]),
      order('2479', 'Fresh Basket', 0, 7, 55, [('Beans', 60, 'w3', false), ('Cabbage', 200, 'w4', false)]),
      order('2477', 'Kumar Retail Mart', 0, 6, 30, [('Brinjal', 80, 'w3', true), ('Ladies finger', 60, 'w2', true)]),
      order('2482', 'Selvam Caterers', 1, 10, 5, [('Onion', 250, 'w1', false)]),
      order('2483', 'Priya Hotel', 1, 10, 30, [('Potato', 70, null, false), ('Drumstick', 30, null, false)]),
      order('2484', 'Sri Murugan Stores', 12, 11, 0, [('Tomato', 500, 'w1', false), ('Onion', 400, 'w2', false)]),
      order('2478', 'Selvam Caterers', -1, 16, 20, [('Onion', 300, 'w1', true)], placedDay: -1),
      order('2476', 'Priya Hotel', -1, 11, 5, [('Carrot', 50, 'w2', true), ('Drumstick', 30, 'w5', true)], placedDay: -1),
    ];
  }

  int _nextOrder = 2485;
  /// Next order number.
  String takeOrderNumber() => '${_nextOrder++}';

  /// A time a number of days before today.
  DateTime _daysAgo(int days, [int hour = 0]) {
    final t = AppClock.today();
    return DateTime(t.year, t.month, t.day - days, hour);
  }

  /// 1 - 7 December, as shown on the monthly report.
  late final List<DayTotal> dayTotals = [
    for (final (ago, orders, kg) in const [
      (7, 9, 980),
      (6, 10, 1120),
      (5, 9, 1050),
      (4, 8, 990),
      (3, 11, 1260),
      (2, 10, 1180),
      (1, 13, 1620),
    ])
      DayTotal(date: _daysAgo(ago), orders: orders, kg: kg),
  ];

  /// Month totals up to yesterday; today's work is added from the live orders.
  final workerTotals = const <WorkerTotal>[
    WorkerTotal(workerId: 'w1', done: 51, given: 54, kg: 2350),
    WorkerTotal(workerId: 'w2', done: 40, given: 43, kg: 1920),
    WorkerTotal(workerId: 'w3', done: 37, given: 38, kg: 1680),
    WorkerTotal(workerId: 'w4', done: 22, given: 24, kg: 1370),
    WorkerTotal(workerId: 'w5', done: 27, given: 28, kg: 880),
  ];

  /// Sample money entries.
  late final List<MoneyEntry> entries = [
    for (final (store, gave, amount, ago) in const [
      ('s1', true, 30000, 6),
      ('s1', false, 20000, 4),
      ('s1', true, 18600, 2),
      ('s1', false, 6000, 1),
      ('s2', true, 9800, 3),
      ('s4', true, 38250, 2),
      ('s3', false, 4500, 1),
      ('s5', false, 2000, 1),
    ])
      MoneyEntry(storeId: store, gave: gave, amount: amount, at: _daysAgo(ago, 10)),
  ];

  /// Sample expenses.
  late final List<Expense> expenses = [
    for (final (category, note, amount, ago, hour) in const [
      (ExpenseCategory.wages, 'Daily wages', 3200, 0, 10),
      (ExpenseCategory.diesel, 'Diesel for tempo', 1500, 0, 9),
      (ExpenseCategory.food, 'Tea and food', 180, 0, 8),
      (ExpenseCategory.packing, 'Packing bags', 2400, 1, 10),
      (ExpenseCategory.rent, 'Shop rent', 18000, 7, 10),
    ])
      Expense(category: category, note: note, amount: amount, at: _daysAgo(ago, hour)),
  ];

  /// Sample backup history.
  late final List<BackupRecord> backups = [
    BackupRecord(at: _daysAgo(0, 2), note: 'Automatic', outcome: BackupOutcome.success),
    BackupRecord(at: _daysAgo(1, 2), note: 'Automatic', outcome: BackupOutcome.success),
    BackupRecord(at: _daysAgo(2, 2), note: 'No internet. Retried at 6:10 AM', outcome: BackupOutcome.retried),
  ];

  /// Closes the change stream.
  void dispose() => _changes.close();
}
