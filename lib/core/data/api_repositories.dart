import 'dart:async';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/models/app_user.dart';
import '../../features/finance/data/finance_repository.dart';
import '../../features/finance/models/finance_models.dart';
import '../../features/orders/data/order_repository.dart';
import '../../features/orders/models/order.dart';
import '../../features/settings/data/settings_repository.dart';
import '../../features/settings/models/settings_models.dart';
import '../../features/workers/data/workforce_repository.dart';
import '../../features/workers/models/worker.dart';
import '../utils/app_clock.dart';
import 'api_client.dart';
import 'app_exception.dart';

/// Small converters from decoded JSON to Dart types. Ids are kept as text and
/// times are shown in the phone's local zone.
Map<String, dynamic> _map(dynamic value) => Map<String, dynamic>.from(value as Map);
List<dynamic> _list(dynamic value) => value as List<dynamic>;
String _id(dynamic value) => value.toString();
DateTime _date(dynamic value) {
  final parsed = DateTime.parse(value.toString());
  return parsed.isUtc ? parsed.toLocal() : parsed;
}
double _number(dynamic value) => (value as num).toDouble();
int _integer(dynamic value) => (value as num).round();

/// Builds the signed-in user and records role and worker id on the client.
AppUser _parseUser(Map<String, dynamic> json, ApiClient api) {
  final role = switch (json['role']) {
    'owner' => UserRole.owner,
    'manager' => UserRole.manager,
    _ => UserRole.worker,
  };
  api.role = json['role'] as String?;
  api.workerId = json['worker_id'] == null ? null : _id(json['worker_id']);
  return AppUser(
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    role: role,
    workerId: api.workerId,
  );
}

/// A team member; an unknown kind of work falls back to loader.
Worker _parseWorker(Map<String, dynamic> json) {
  final roleName = (json['role'] ?? json['work_role'] ?? 'loader').toString().toLowerCase();
  final workRole = WorkRole.values.where((r) => r.name == roleName).firstOrNull ?? WorkRole.loader;
  return Worker(
    id: _id(json['id']),
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    role: workRole,
    canLogin: json['can_login'] as bool? ?? true,
    onDuty: json['on_duty'] as bool? ?? true,
    isManager: json['is_manager'] as bool? ?? false,
  );
}

/// An order. The visible order number is used as the app's order id.
Order _parseOrder(Map<String, dynamic> json) => Order(
      id: _id(json['number'] ?? json['id']),
      storeName: json['store_name'] as String? ?? '',
      packDate: _date(json['pack_date']),
      placedAt: _date(json['placed_at']),
      items: [for (final raw in _list(json['items'] ?? const [])) _parseOrderItem(_map(raw))],
    );

/// One vegetable line of an order.
OrderItem _parseOrderItem(Map<String, dynamic> json) => OrderItem(
      id: _id(json['id']),
      vegetable: json['vegetable'] as String? ?? '',
      kg: _number(json['kg']),
      workerId: json['worker_id'] == null ? null : _id(json['worker_id']),
      packed: json['packed'] as bool? ?? false,
    );

/// Sign-in and sign-out against the backend.
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this.api);
  final ApiClient api;

  @override
  Future<PhoneStatus> checkPhone(String phone) async {
    final response = _map(await api.post('/auth/check', authenticated: false, body: {'phone': _digits(phone)}));
    return switch (response['status']) {
      'owner_login' => PhoneStatus.ownerLogin,
      'member' => PhoneStatus.member,
      'set_pin' => PhoneStatus.setPin,
      'disabled' => PhoneStatus.disabled,
      _ => PhoneStatus.unknown,
    };
  }

  @override
  Future<AppUser> login({required String phone, required String password}) =>
      _session('/auth/login', {'phone': _digits(phone), 'password': password});

  @override
  Future<AppUser> join({required String name, required String phone, required String pin}) =>
      _session('/auth/register', {'name': name.trim(), 'phone': _digits(phone), 'pin': pin});

  @override
  Future<AppUser> setPin({required String phone, required String pin}) =>
      _session('/auth/set-pin', {'phone': _digits(phone), 'pin': pin});

  /// Shared by login, join and set PIN: stores the token and returns the user.
  Future<AppUser> _session(String path, Map<String, Object?> body) async {
    final response = _map(await api.post(path, authenticated: false, body: body));
    api.token = response['token'] as String;
    return _parseUser(_map(response['user']), api);
  }

  /// Removes spaces and symbols from a typed number.
  String _digits(String phone) => phone.replaceAll(RegExp(r'\D'), '');

  @override
  Future<AppUser?> currentUser() async {
    if (api.token == null) return null;
    return _parseUser(_map(await api.get('/auth/me')), api);
  }

  @override
  Future<void> logout() async {
    try {
      if (api.token != null) await api.post('/auth/logout');
    } finally {
      api.clearSession();
    }
  }
}

/// Orders, stores and statistics. Workers use their own endpoints and see only
/// what concerns them.
class ApiOrderRepository implements OrderRepository {
  ApiOrderRepository(this.api);
  final ApiClient api;
  @override
  /// The server pushes nothing; the app polls instead.
  Stream<void> get changes => const Stream<void>.empty();

  /// Order number -> server id, remembered from the last list so cancelling needs no extra download.
  final Map<String, String> _serverIds = {};

  @override
  /// For owner and manager, the full list. For a worker, their tasks regrouped
  /// into orders.
  Future<List<Order>> fetchOrders() async {
    if (api.role != 'worker') {
      final rows = _list(await api.get('/orders')).map(_map).toList();
      _serverIds
        ..clear()
        ..addEntries([for (final r in rows) MapEntry(_id(r['number'] ?? r['id']), _id(r['id']))]);
      return [for (final row in rows) _parseOrder(row)];
    }
    final tasks = _list(await api.get('/worker/tasks'));
    final grouped = <String, Order>{};
    for (final raw in tasks) {
      final task = _map(raw);
      final orderId = _id(task['order_id']);
      grouped.putIfAbsent(orderId, () {
        final items = [for (final entry in _list(task['items_on_order'])) _parseOrderItem(_map(entry))];
        return Order(
          id: _id(task['order_number']),
          storeName: task['store_name'] as String? ?? '',
          packDate: _date(task['pack_date']),
          placedAt: _date(task['placed_at']),
          items: items,
        );
      });
    }
    return grouped.values.toList()..sort((a, b) => a.packDate.compareTo(b.packDate));
  }

  @override
  Future<List<Store>> fetchStores() async {
    if (api.role == 'worker') return const [];
    return [
      for (final raw in _list(await api.get('/stores')))
        () {
          final row = _map(raw);
          return Store(id: _id(row['id']), name: row['name'] as String? ?? '', phone: row['phone'] as String? ?? '');
        }(),
    ];
  }

  @override
  /// Totals for earlier days; not available to workers.
  Future<List<DayTotal>> fetchDayTotals() async {
    if (api.role == 'worker') return const [];
    final rows = _list(await api.get('/stats/day-totals'));
    return [for (final raw in rows) () {
      final row = _map(raw);
      return DayTotal(date: _date(row['date']), orders: _integer(row['orders']), kg: _integer(row['kg']));
    }()];
  }

  @override
  /// Each worker's month so far. A worker's own figures are worked out on the phone
  /// from their tasks.
  Future<List<WorkerTotal>> fetchWorkerTotals() async {
    if (api.role == 'worker') {
      final workerId = api.workerId;
      if (workerId == null) return const [];
      final orders = await fetchOrders();
      final today = AppClock.today();
      final monthStart = DateTime(today.year, today.month);
      final prior = orders.where((o) => !o.packDate.isBefore(monthStart) && o.packDate.isBefore(today))
          .expand((o) => o.items).where((i) => i.workerId == workerId).toList();
      return [WorkerTotal(workerId: workerId, given: prior.length, done: prior.where((i) => i.packed).length,
          kg: prior.where((i) => i.packed).fold(0.0, (sum, item) => sum + item.kg).round())];
    }
    final rows = _list(await api.get('/stats/worker-totals'));
    return [for (final raw in rows) () {
      final row = _map(raw);
      return WorkerTotal(workerId: _id(row['worker_id']), done: _integer(row['done']),
          given: _integer(row['given']), kg: _integer(row['kg']));
    }()];
  }

  @override
  /// Sends the date as YYYY-MM-DD, without a time or zone.
  Future<Order> createOrder({required String storeName, required DateTime packDate, required List<NewItem> items}) async {
    final response = _map(await api.post('/orders', body: {
      'store_name': storeName,
      'pack_date': '${packDate.year.toString().padLeft(4, '0')}-${packDate.month.toString().padLeft(2, '0')}-${packDate.day.toString().padLeft(2, '0')}',
      'items': [for (final item in items) {'vegetable': item.vegetable, 'kg': item.kg, 'worker_id': item.workerId == null ? null : int.tryParse(item.workerId!)}],
    }));
    return _parseOrder(response);
  }

  @override
  Future<void> assignWorker(String itemId, String? workerId) async {
    await api.patch('/order-items/$itemId', body: {'worker_id': workerId == null ? null : int.tryParse(workerId)});
  }

  @override
  Future<void> markPacked(String itemId) async {
    if (api.role != 'worker') throw const AppException('Only the assigned worker can complete a task.');
    await api.patch('/worker/tasks/$itemId/complete');
  }

  @override
  /// The server needs its own id, so look it up from the order number first.
  Future<void> cancelOrder(String orderId) async {
    var serverId = _serverIds[orderId];
    if (serverId == null) {
      await fetchOrders();
      serverId = _serverIds[orderId];
    }
    if (serverId == null) throw const AppException('Order not found');
    await api.delete('/orders/$serverId');
  }
}

/// Team members.
class ApiWorkforceRepository implements WorkforceRepository {
  ApiWorkforceRepository(this.api);
  final ApiClient api;
  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<List<Worker>> fetchWorkers() async {
    final path = api.role == 'worker' ? '/worker/team' : '/workers';
    return [for (final raw in _list(await api.get(path))) _parseWorker(_map(raw))];
  }

  @override
  /// An empty id means a new person; otherwise the existing one is updated.
  Future<void> saveWorker(Worker worker) async {
    final body = {'name': worker.name, 'phone': _digits(worker.phone), 'work_role': worker.role.name,
      'can_login': worker.canLogin, 'on_duty': worker.onDuty, 'is_manager': worker.isManager};
    if (worker.id.isEmpty) {
      await api.post('/workers', body: body);
    } else {
      await api.patch('/workers/${worker.id}', body: body);
    }
  }

  @override
  Future<void> removeWorker(String id) async {
    await api.delete('/workers/$id');
  }

  @override
  Future<void> resetPin(String id) async {
    await api.post('/workers/$id/reset-pin');
  }

  String _digits(String phone) => phone.replaceAll(RegExp(r'\D'), '');
}

/// Money entries and expenses; only the owner gets data.
class ApiFinanceRepository implements FinanceRepository {
  ApiFinanceRepository(this.api);
  final ApiClient api;
  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<List<MoneyEntry>> fetchEntries() async {
    if (api.role != 'owner') return const [];
    final rows = _list(await api.get('/finance/entries'));
    return [for (final raw in rows) () {
      final row = _map(raw);
      return MoneyEntry(storeId: _id(row['store_id']), gave: row['gave'] as bool,
          amount: _integer(row['amount']), note: row['note'] as String? ?? '', at: _date(row['at']));
    }()];
  }

  @override
  Future<void> addEntry(MoneyEntry entry) async {
    await api.post('/finance/entries', body: {
      'store_id': int.tryParse(entry.storeId), 'gave': entry.gave, 'amount': entry.amount, 'note': entry.note,
    });
  }

  @override
  Future<List<Expense>> fetchExpenses() async {
    if (api.role != 'owner') return const [];
    final rows = _list(await api.get('/finance/expenses'));
    return [for (final raw in rows) () {
      final row = _map(raw);
      final category = ExpenseCategory.values.where((e) => e.name == row['category']).firstOrNull ?? ExpenseCategory.other;
      return Expense(category: category, amount: _integer(row['amount']), at: _date(row['at']), note: row['note'] as String? ?? '');
    }()];
  }

  @override
  Future<void> addExpense(Expense expense) async {
    await api.post('/finance/expenses', body: {
      'category': expense.category.name, 'amount': expense.amount, 'note': expense.note,
    });
  }
}

/// Business profile and backups.
class ApiSettingsRepository implements SettingsRepository {
  ApiSettingsRepository(this.api);
  final ApiClient api;
  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<BusinessProfile> fetchProfile() async {
    final row = _map(await api.get('/settings/business'));
    return BusinessProfile(name: row['name'] as String? ?? '', ownerName: row['owner_name'] as String? ?? '',
        phone: row['phone'] as String? ?? '', address: row['address'] as String? ?? '', gstin: row['gstin'] as String? ?? '',
        language: row['language'] == 'tamil' ? AppLanguage.tamil : AppLanguage.english);
  }

  @override
  Future<void> saveProfile(BusinessProfile profile) async {
    await api.put('/settings/business', body: {
      'name': profile.name, 'owner_name': profile.ownerName, 'phone': _digits(profile.phone), 'address': profile.address,
      'gstin': profile.gstin.toUpperCase(), 'language': profile.language == AppLanguage.tamil ? 'tamil' : 'english',
    });
  }

  @override
  Future<List<BackupRecord>> fetchBackups() async {
    if (api.role != 'owner') return const [];
    final rows = _list(await api.get('/backups'));
    return [for (final raw in rows) () {
      final row = _map(raw);
      final outcome = switch (row['outcome']) {
        'retried' => BackupOutcome.retried,
        'failed' => BackupOutcome.failed,
        _ => BackupOutcome.success,
      };
      return BackupRecord(at: _date(row['at']), note: row['note'] as String? ?? '', outcome: outcome);
    }()];
  }

  @override
  Future<BackupRecord> runBackup() async {
    final row = _map(await api.post('/backups'));
    final outcome = switch (row['outcome']) {
      'retried' => BackupOutcome.retried,
      'failed' => BackupOutcome.failed,
      _ => BackupOutcome.success,
    };
    return BackupRecord(at: _date(row['at']), note: row['note'] as String? ?? '', outcome: outcome);
  }

  String _digits(String phone) => phone.replaceAll(RegExp(r'\D'), '');
}
