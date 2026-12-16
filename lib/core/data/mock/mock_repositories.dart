import '../../../features/auth/data/auth_repository.dart';
import '../../../features/auth/models/app_user.dart';
import '../../../features/finance/data/finance_repository.dart';
import '../../../features/finance/models/finance_models.dart';
import '../../../features/orders/data/order_repository.dart';
import '../../../features/orders/models/order.dart';
import '../../../features/settings/data/settings_repository.dart';
import '../../../features/settings/models/settings_models.dart';
import '../../../features/workers/data/workforce_repository.dart';
import '../../../features/workers/models/worker.dart';
import '../../utils/app_clock.dart';
import '../app_exception.dart';
import 'mock_database.dart';

/// Keeps only the digits of a phone number.
String _digits(String phone) => phone.replaceAll(RegExp(r'[^0-9]'), '');

/// `9876543210` -> `98765 43210`
String _display(String phone) {
  final d = _digits(phone);
  return d.length == 10 ? '${d.substring(0, 5)} ${d.substring(5)}' : d;
}

/// Sign-in against the sample data, following the same rules as the server.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this.db);
  final MockDatabase db;

  bool _isOwner(String digits) => digits == MockDatabase.ownerPhone;

  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<void> logout() async {}

  AppUser _owner() => AppUser(name: db.profile.ownerName, phone: _display(MockDatabase.ownerPhone), role: UserRole.owner);

  AppUser _member(Worker w) =>
      AppUser(name: w.name, phone: w.phone, role: w.isManager ? UserRole.manager : UserRole.worker, workerId: w.id);

  Worker? _find(String digits) => db.workers.where((w) => _digits(w.phone) == digits && w.canLogin).firstOrNull;

  @override
  Future<PhoneStatus> checkPhone(String phone) => db.run(() {
        final digits = _digits(phone);
        if (_isOwner(digits)) return PhoneStatus.ownerLogin;
        if (_find(digits) != null) return db.noPin.contains(digits) ? PhoneStatus.setPin : PhoneStatus.member;
        final off = db.workers.any((w) => _digits(w.phone) == digits && !w.canLogin);
        return off ? PhoneStatus.disabled : PhoneStatus.unknown;
      });

  @override
  Future<AppUser> login({required String phone, required String password}) => db.run(() {
        final digits = _digits(phone);
        if (_isOwner(digits)) {
          if (password != (db.passwords[digits] ?? MockDatabase.defaultPassword)) throw const AuthException();
          return _owner();
        }
        final member = _find(digits);
        if (member == null) throw const AuthException('This number is not registered. Join first.');
        if (db.noPin.contains(digits)) throw const AuthException('Set your PIN first');
        if (password != (db.passwords[digits] ?? MockDatabase.defaultPin)) throw const AuthException('Wrong PIN');
        return _member(member);
      });

  @override
  Future<AppUser> join({required String name, required String phone, required String pin}) => db.run(() {
        final digits = _digits(phone);
        if (_isOwner(digits) || db.workers.any((w) => _digits(w.phone) == digits)) {
          throw const AuthException('This number has already joined. Please sign in.');
        }
        final worker = Worker(id: 'r-$digits', name: name, phone: _display(phone));
        db.workers.add(worker);
        db.passwords[digits] = pin;
        db.notify();
        return _member(worker);
      });

  @override
  Future<AppUser> setPin({required String phone, required String pin}) => db.run(() {
        final digits = _digits(phone);
        final member = _find(digits);
        if (member == null || !db.noPin.contains(digits)) throw const AuthException('A PIN is already set. Ask the owner to reset it.');
        db.noPin.remove(digits);
        db.passwords[digits] = pin;
        return _member(member);
      });
}

/// Orders in memory.
class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<List<Order>> fetchOrders() => db.run(() => List.of(db.orders));

  @override
  Future<List<Store>> fetchStores() => db.run(() => List.of(db.stores));

  @override
  Future<List<DayTotal>> fetchDayTotals() => db.run(() => List.of(db.dayTotals));

  @override
  Future<List<WorkerTotal>> fetchWorkerTotals() => db.run(() => List.of(db.workerTotals));

  @override
  Future<Order> createOrder({required String storeName, required DateTime packDate, required List<NewItem> items}) =>
      db.run(() {
        if (!db.stores.any((s) => s.name == storeName)) {
          db.stores.add(Store(id: 's${db.stores.length + 1}', name: storeName));
        }
        final no = db.takeOrderNumber();
        final order = Order(
          id: no,
          storeName: storeName,
          packDate: packDate,
          placedAt: AppClock.now(),
          items: [
            for (var i = 0; i < items.length; i++)
              OrderItem(id: '$no-$i', vegetable: items[i].vegetable, kg: items[i].kg, workerId: items[i].workerId),
          ],
        );
        db.orders.insert(0, order);
        db.notify();
        return order;
      });

  /// Changes one line and announces it.
  void _updateItem(String itemId, OrderItem Function(OrderItem) change) {
    final at = db.orders.indexWhere((o) => o.items.any((i) => i.id == itemId));
    if (at < 0) throw const AppException('This order was cancelled.');
    final order = db.orders[at];
    db.orders[at] = order.withItems([for (final i in order.items) i.id == itemId ? change(i) : i]);
    db.notify();
  }

  @override
  Future<void> assignWorker(String itemId, String? workerId) =>
      db.run(() => _updateItem(itemId, (i) => i.copyWith(workerId: workerId, clearWorker: workerId == null)));

  @override
  Future<void> markPacked(String itemId) => db.run(() => _updateItem(itemId, (i) => i.copyWith(packed: true)));

  @override
  Future<void> cancelOrder(String orderId) => db.run(() {
        db.orders.removeWhere((o) => o.id == orderId);
        db.notify();
      });
}

/// The team in memory, with the server's checks.
class MockWorkforceRepository implements WorkforceRepository {
  MockWorkforceRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<List<Worker>> fetchWorkers() => db.run(() => List.of(db.workers));

  @override
  Future<void> saveWorker(Worker worker) => db.run(() {
        final digits = _digits(worker.phone);
        final taken = digits == MockDatabase.ownerPhone ||
            db.workers.any((w) => w.id != worker.id && _digits(w.phone) == digits);
        if (taken) throw const AppException('This mobile number is already in use.');
        final saved = worker.copyWith(phone: _display(worker.phone));
        final at = db.workers.indexWhere((w) => w.id == worker.id);
        if (at < 0) {
          db.workers.add(saved.copyWith(id: 'a-$digits'));
          db.noPin.add(digits);
        } else {
          db.workers[at] = saved;
        }
        db.notify();
      });

  @override
  Future<void> resetPin(String id) => db.run(() {
        final worker = db.workers.where((w) => w.id == id).firstOrNull;
        if (worker == null) throw const AppException('This person has no login');
        db.noPin.add(_digits(worker.phone));
        db.passwords.remove(_digits(worker.phone));
      });

  @override
  Future<void> removeWorker(String id) => db.run(() {
        if (db.orders.any((o) => o.items.any((i) => i.workerId == id && !i.packed))) {
          throw const AppException('Give their unpacked orders to another worker first.');
        }
        db.workers.removeWhere((w) => w.id == id);
        db.notify();
      });
}

/// Money data in memory.
class MockFinanceRepository implements FinanceRepository {
  MockFinanceRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<List<MoneyEntry>> fetchEntries() => db.run(() => List.of(db.entries));

  @override
  Future<void> addEntry(MoneyEntry entry) => db.run(() {
        db.entries.add(entry);
        db.notify();
      });

  @override
  Future<List<Expense>> fetchExpenses() => db.run(() => List.of(db.expenses));

  @override
  Future<void> addExpense(Expense expense) => db.run(() {
        db.expenses.add(expense);
        db.notify();
      });
}

/// Profile and backups in memory.
class MockSettingsRepository implements SettingsRepository {
  MockSettingsRepository(this.db);
  final MockDatabase db;

  @override
  Stream<void> get changes => db.changes;

  @override
  Future<BusinessProfile> fetchProfile() => db.run(() => db.profile);

  @override
  Future<void> saveProfile(BusinessProfile profile) => db.run(() {
        db.profile = profile;
        db.notify();
      });

  @override
  Future<List<BackupRecord>> fetchBackups() => db.run(() => List.of(db.backups));

  @override
  Future<BackupRecord> runBackup() => db.run(() {
        final record = BackupRecord(at: AppClock.now(), note: 'Manual', outcome: BackupOutcome.success);
        db.backups.insert(0, record);
        db.notify();
        return record;
      });
}
