import '../../../core/data/change_source.dart';
import '../models/order.dart';

/// Orders, stores, task changes and earlier totals.
abstract class OrderRepository implements ChangeSource {
  Future<List<Order>> fetchOrders();
  Future<List<Store>> fetchStores();

  /// Totals for earlier days of this month (before today).
  Future<List<DayTotal>> fetchDayTotals();
  Future<List<WorkerTotal>> fetchWorkerTotals();

  /// Creates the order, adding the store when its name is new.
  Future<Order> createOrder({required String storeName, required DateTime packDate, required List<NewItem> items});

  /// Passing a null worker clears the assignment.
  Future<void> assignWorker(String itemId, String? workerId);
  Future<void> markPacked(String itemId);
  Future<void> cancelOrder(String orderId);
}
