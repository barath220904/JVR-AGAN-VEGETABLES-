import '../../../core/utils/date_format.dart';
import '../models/order.dart';

/// Display strings for orders, kept out of widgets so they can be tested.
abstract final class OrderText {
  /// `Deliver today, 4:00 PM` / `Delivered 7 Dec, 6:40 PM` / `Was due 7 Dec`.
  static String when(Order o) {
    switch (o.status) {
      case OrderStatus.pending:
      case OrderStatus.inProgress:
        return 'Deliver ${AppDates.relativeDay(o.deliveryAt)}, ${AppDates.time(o.deliveryAt)}';
      case OrderStatus.completed:
        final d = o.completedAt ?? o.deliveryAt;
        return 'Delivered ${AppDates.dayMonth(d)}, ${AppDates.time(d)}';
      case OrderStatus.cancelled:
        return 'Was due ${AppDates.dayMonth(o.deliveryAt)}';
    }
  }

  /// `Customer since 2019`
  static String customerSince(int year) => 'Customer since $year';

  /// `No workers` / `1 worker` / `2 workers`
  static String workers(int n) => n == 0 ? 'No workers' : '$n worker${n == 1 ? '' : 's'}';
}
