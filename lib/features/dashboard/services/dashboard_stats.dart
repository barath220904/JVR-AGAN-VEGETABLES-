import '../../../core/utils/date_format.dart';
import '../../orders/models/order.dart';

class OrderCounts {
  const OrderCounts({required this.pending, required this.completed, required this.upcoming, required this.inProgress});
  final int pending;
  final int completed;
  final int upcoming;
  final int inProgress;
}

/// Counts shown on the dashboards.
class DashboardStats {
  const DashboardStats();

  /// Pending = open orders due today or earlier; upcoming = open orders for later days.
  OrderCounts orderCounts(Iterable<Order> orders, DateTime today) {
    var pending = 0, completed = 0, upcoming = 0, progress = 0;
    for (final o in orders) {
      if (o.status == OrderStatus.completed) completed++;
      if (o.status == OrderStatus.inProgress) progress++;
      if (o.status == OrderStatus.pending) {
        if (AppDates.daysFromToday(o.deliveryAt) > 0) {
          upcoming++;
        } else {
          pending++;
        }
      }
    }
    return OrderCounts(pending: pending, completed: completed, upcoming: upcoming, inProgress: progress);
  }

  /// Upcoming orders that still have no workers.
  int upcomingWithoutWorkers(Iterable<Order> orders) => orders
      .where((o) => o.status == OrderStatus.pending && AppDates.daysFromToday(o.deliveryAt) > 0 && o.workerIds.isEmpty)
      .length;

  /// Upcoming open orders without workers, grouped by delivery day (sorted).
  Map<DateTime, int> upcomingNeedingWorkersByDay(Iterable<Order> orders) {
    final map = <DateTime, int>{};
    for (final o in orders) {
      if (o.status == OrderStatus.pending && AppDates.daysFromToday(o.deliveryAt) > 0 && o.workerIds.isEmpty) {
        final d = DateTime(o.deliveryAt.year, o.deliveryAt.month, o.deliveryAt.day);
        map.update(d, (v) => v + 1, ifAbsent: () => 1);
      }
    }
    final keys = map.keys.toList()..sort();
    return {for (final k in keys) k: map[k]!};
  }
}
