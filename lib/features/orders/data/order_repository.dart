import '../../../core/data/change_source.dart';
import '../models/order.dart';

abstract class OrderRepository implements ChangeSource {
  Future<List<Order>> fetchOrders();
  Future<Order> createOrder(NewOrderInput input);
  Future<void> setStatus(String orderId, OrderStatus status, {required String by});
}
