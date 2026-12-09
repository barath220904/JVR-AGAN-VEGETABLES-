import '../../../core/utils/money.dart';

enum OrderStatus {
  pending('Pending'),
  inProgress('In Progress'),
  completed('Completed'),
  cancelled('Cancelled');

  const OrderStatus(this.label);
  final String label;
}

enum PayState {
  paid('Paid'),
  partial('Partial'),
  unpaid('Unpaid');

  const PayState(this.label);
  final String label;
}

class OrderItem {
  const OrderItem({required this.vegetable, required this.quantity, required this.unit, required this.rate});

  final String vegetable;
  final double quantity;
  final String unit;

  /// Price per [unit] in rupees.
  final int rate;

  int get amount => (quantity * rate).round();

  /// `Tomato 600 kg`
  String get shortText => '$vegetable ${Money.qty(quantity)} $unit';

  /// `600 kg × ₹32`
  String get priceText => '${Money.qty(quantity)} $unit × ${Money.rupees(rate)}';
}

class Order {
  const Order({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.items,
    required this.deliveryAt,
    required this.placedAt,
    required this.placedBy,
    this.location = '',
    this.notes = '',
    this.status = OrderStatus.pending,
    this.paidAmount = 0,
    this.workerIds = const [],
    this.assignedAt,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    this.cancelledBy,
  });

  /// Order number shown as `#2481`.
  final String id;
  final String customerId;
  final String customerName;
  final List<OrderItem> items;
  final DateTime deliveryAt;
  final DateTime placedAt;
  final String placedBy;
  final String location;
  final String notes;
  final OrderStatus status;
  final int paidAmount;
  final List<String> workerIds;
  final DateTime? assignedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? cancelledBy;

  int get total => items.fold(0, (s, i) => s + i.amount);
  int get due => (total - paidAmount).clamp(0, total);

  PayState get payState {
    if (paidAmount <= 0) return PayState.unpaid;
    if (paidAmount >= total) return PayState.paid;
    return PayState.partial;
  }

  /// Share of the total already received, 0.0 - 1.0.
  double get paidFraction => total == 0 ? 0 : (paidAmount / total).clamp(0.0, 1.0);

  String get itemsSummary => items.map((i) => i.shortText).join(', ');

  bool get isOpen => status == OrderStatus.pending || status == OrderStatus.inProgress;

  Order copyWith({
    OrderStatus? status,
    int? paidAmount,
    List<String>? workerIds,
    DateTime? assignedAt,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? cancelledAt,
    String? cancelledBy,
  }) =>
      Order(
        id: id,
        customerId: customerId,
        customerName: customerName,
        items: items,
        deliveryAt: deliveryAt,
        placedAt: placedAt,
        placedBy: placedBy,
        location: location,
        notes: notes,
        status: status ?? this.status,
        paidAmount: paidAmount ?? this.paidAmount,
        workerIds: workerIds ?? this.workerIds,
        assignedAt: assignedAt ?? this.assignedAt,
        startedAt: startedAt ?? this.startedAt,
        completedAt: completedAt ?? this.completedAt,
        cancelledAt: cancelledAt ?? this.cancelledAt,
        cancelledBy: cancelledBy ?? this.cancelledBy,
      );
}

/// Data collected by the Create order form.
class NewOrderInput {
  const NewOrderInput({
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.items,
    required this.deliveryAt,
    required this.location,
    required this.notes,
    required this.placedBy,
    this.isNewCustomer = false,
  });

  final String? customerId;
  final String customerName;
  final String customerPhone;
  final List<OrderItem> items;
  final DateTime deliveryAt;
  final String location;
  final String notes;
  final String placedBy;
  final bool isNewCustomer;
}
