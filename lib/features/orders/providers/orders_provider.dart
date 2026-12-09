import '../../../core/state/repo_notifier.dart';
import '../data/order_repository.dart';
import '../models/order.dart';

class OrdersProvider extends RepoNotifier {
  OrdersProvider(this._repo) : super(_repo.changes);
  final OrderRepository _repo;

  List<Order> _orders = const [];

  /// Pending first (earliest delivery first), then in progress, completed, cancelled.
  List<Order> get orders => _orders;

  @override
  Future<void> fetch() async {
    final list = [...await _repo.fetchOrders()];
    int rank(OrderStatus s) => s.index;
    list.sort((a, b) {
      final r = rank(a.status).compareTo(rank(b.status));
      if (r != 0) return r;
      return a.status == OrderStatus.completed || a.status == OrderStatus.cancelled
          ? b.deliveryAt.compareTo(a.deliveryAt)
          : a.deliveryAt.compareTo(b.deliveryAt);
    });
    _orders = list;
  }

  Order? byId(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  Iterable<Order> forCustomer(String customerId) => _orders.where((o) => o.customerId == customerId);

  int countFor(OrderStatus? s) => s == null ? _orders.length : _orders.where((o) => o.status == s).length;

  Future<Order> createOrder(NewOrderInput input) async {
    final o = await _repo.createOrder(input);
    await refresh();
    return o;
  }

  Future<void> setStatus(String orderId, OrderStatus status, {required String by}) async {
    await _repo.setStatus(orderId, status, by: by);
    await refresh();
  }
}
