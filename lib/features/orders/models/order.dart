import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';

/// A shop or mess that places orders.
class Store {
  const Store({required this.id, required this.name, this.phone = ''});
  final String id;
  final String name;
  final String phone;
}

/// One vegetable on an order. This is also the unit of work ("task") for a worker.
class OrderItem {
  const OrderItem({required this.id, required this.vegetable, required this.kg, this.workerId, this.packed = false});

  final String id;
  final String vegetable;
  final double kg;
  final String? workerId;
  final bool packed;

  String get kgText => Money.qty(kg);

  /// `Tomato 100 kg`
  String get shortText => '$vegetable $kgText kg';

  /// A changed copy. Use [clearWorker] to remove the worker, since passing null keeps them.
  OrderItem copyWith({String? workerId, bool clearWorker = false, bool? packed}) => OrderItem(
        id: id,
        vegetable: vegetable,
        kg: kg,
        workerId: clearWorker ? null : (workerId ?? this.workerId),
        packed: packed ?? this.packed,
      );
}

/// One store's order for one packing day.
class Order {
  const Order({
    required this.id,
    required this.storeName,
    required this.items,
    required this.packDate,
    required this.placedAt,
  });

  /// Order number shown as `#2481`.
  final String id;
  final String storeName;
  final List<OrderItem> items;

  /// The day the order has to be packed (date only).
  final DateTime packDate;
  final DateTime placedAt;

  /// True when every line is packed.
  bool get isPacked => items.every((i) => i.packed);

  /// 0 is today, positive is later, negative is overdue.
  int get daysAhead => AppDates.daysFromToday(packDate);

  /// The day the order is listed as due tomorrow on the Reminders screen.
  DateTime get reminderDate => DateTime(packDate.year, packDate.month, packDate.day - 1);

  /// `Ordered 9:10 AM`, or `For Wed, 9 Dec` for later days.
  String get whenText {
    if (daysAhead <= 0) return 'Ordered ${AppDates.time(placedAt)}';
    final base = 'For ${AppDates.dowDayMonth(packDate)}';
    return base;
  }

  /// The same order with different lines.
  Order withItems(List<OrderItem> next) =>
      Order(id: id, storeName: storeName, items: next, packDate: packDate, placedAt: placedAt);
}

/// A vegetable line entered on the New order screen.
class NewItem {
  const NewItem({required this.vegetable, required this.kg, this.workerId});
  final String vegetable;
  final double kg;
  final String? workerId;
}

/// Totals for a past day, used by the Home chart and the monthly report.
class DayTotal {
  const DayTotal({required this.date, required this.orders, required this.kg});
  final DateTime date;
  final int orders;
  final int kg;
}

/// A worker's totals for the earlier days of the current month.
class WorkerTotal {
  const WorkerTotal({required this.workerId, required this.done, required this.given, required this.kg});
  final String workerId;
  final int done;
  final int given;
  final int kg;
}
