import '../../../core/state/repo_notifier.dart';
import '../data/order_repository.dart';
import '../models/order.dart';

/// A single task: one item together with the order it belongs to.
typedef Task = ({Order order, OrderItem item});

/// Orders and tasks for every role, with the views the screens need.
class OrdersProvider extends RepoNotifier {
  OrdersProvider(this._repo) : super(_repo.changes);
  final OrderRepository _repo;

  List<Order> orders = const [];
  List<Store> stores = const [];
  List<DayTotal> dayTotals = const [];
  List<WorkerTotal> workerTotals = const [];

  @override
  Future<void> fetch() async {
    final r = await Future.wait<Object>([
      _repo.fetchOrders(),
      _repo.fetchStores(),
      _repo.fetchDayTotals(),
      _repo.fetchWorkerTotals(),
    ]);
    orders = r[0] as List<Order>;
    stores = r[1] as List<Store>;
    dayTotals = r[2] as List<DayTotal>;
    workerTotals = r[3] as List<WorkerTotal>;
  }

  /// The order with this number, if loaded.
  Order? byId(String id) => orders.where((o) => o.id == id).firstOrNull;
  /// Finds a store ignoring case and surrounding spaces.
  Store? storeByName(String name) {
    final key = name.trim().toLowerCase();
    return stores.where((s) => s.name.trim().toLowerCase() == key).firstOrNull;
  }
  /// The store with this id.
  Store? storeById(String id) => stores.where((s) => s.id == id).firstOrNull;

  /// Orders to pack today.
  List<Order> get today => orders.where((o) => o.daysAhead == 0).toList();
  /// Orders to pack tomorrow.
  List<Order> get tomorrow => orders.where((o) => o.daysAhead == 1).toList();

  /// Orders after tomorrow, soonest first.
  List<Order> get later => orders.where((o) => o.daysAhead > 1).toList()..sort((a, b) => a.packDate.compareTo(b.packDate));

  /// Orders whose packing date has passed with something still unpacked, oldest first.
  List<Order> get overdue =>
      orders.where((o) => o.daysAhead < 0 && !o.isPacked).toList()..sort((a, b) => a.packDate.compareTo(b.packDate));
  /// Each unpacked line of the overdue orders.
  List<Task> get overdueTasks => [
        for (final o in overdue)
          for (final i in o.items)
            if (!i.packed) (order: o, item: i),
      ];

  /// Every order line paired with its order.
  Iterable<Task> get tasks => orders.expand((o) => o.items.map((i) => (order: o, item: i)));
  /// Lines due today.
  List<Task> get todayTasks => tasks.where((t) => t.order.daysAhead == 0).toList();
  /// Lines given to one worker.
  List<Task> tasksOf(String? workerId) => tasks.where((t) => t.item.workerId == workerId).toList();
  /// One line by its id.
  Task? taskById(String itemId) => tasks.where((t) => t.item.id == itemId).firstOrNull;

  /// The changes below save through the repository and then reload.
  Future<Order> createOrder({required String storeName, required DateTime packDate, required List<NewItem> items}) async {
    final order = await _repo.createOrder(storeName: storeName, packDate: packDate, items: items);
    await refresh();
    return order;
  }

  Future<void> assignWorker(String itemId, String? workerId) async {
    await _repo.assignWorker(itemId, workerId);
    await refresh();
  }

  Future<void> markPacked(String itemId) async {
    await _repo.markPacked(itemId);
    await refresh();
  }

  Future<void> cancelOrder(String orderId) async {
    await _repo.cancelOrder(orderId);
    await refresh();
  }
}
