/// A customer who buys vegetables on credit.
class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.area,
    required this.phone,
    this.address = '',
    this.since = 2021,
    this.dueDate,
    this.openingBalance = 0,
  });

  final String id;
  final String name;
  final String area;
  final String phone;
  final String address;
  final int since;

  /// Date by which the outstanding balance is expected to be paid.
  final DateTime? dueDate;

  /// Balance carried from before the ledger starts.
  final int openingBalance;

  Customer copyWith({DateTime? dueDate}) => Customer(
        id: id,
        name: name,
        area: area,
        phone: phone,
        address: address,
        since: since,
        dueDate: dueDate ?? this.dueDate,
        openingBalance: openingBalance,
      );
}

/// A farmer or agent we buy from. We owe them money.
class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    required this.village,
    required this.phone,
    this.products = '',
    this.dueDate,
    this.openingBalance = 0,
  });

  final String id;
  final String name;
  final String village;
  final String phone;
  final String products;
  final DateTime? dueDate;
  final int openingBalance;
}
