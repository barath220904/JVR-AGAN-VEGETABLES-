enum PayMethod {
  cash('Cash'),
  upi('UPI'),
  bank('Bank'),
  cheque('Cheque');

  const PayMethod(this.label);
  final String label;
}

/// What a ledger line means. Customer ledgers use sale/payment/cancellation;
/// supplier ledgers use purchase/supplierPayment.
enum LedgerType { sale, payment, cancellation, purchase, supplierPayment }

/// One line in a customer or supplier ledger.
/// [amount] is always positive; [delta] gives the signed effect on the balance.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.partyId,
    required this.type,
    required this.date,
    required this.amount,
    required this.title,
    this.subtitle = '',
    this.method,
    this.reference,
    this.orderId,
    this.isLive = false,
  });

  final String id;
  final String partyId;
  final LedgerType type;

  /// Date and time of the entry.
  final DateTime date;
  final int amount;
  final String title;
  final String subtitle;
  final PayMethod? method;
  final String? reference;
  final String? orderId;

  /// True when created during this session. Dashboard figures add live entries to
  /// the aggregate baseline supplied by the backend.
  final bool isLive;

  bool get isPayment => type == LedgerType.payment || type == LedgerType.supplierPayment;

  /// Customer: sale raises the balance, payment/cancellation lowers it.
  /// Supplier: purchase raises what we owe, payment lowers it.
  int get delta {
    switch (type) {
      case LedgerType.sale:
      case LedgerType.purchase:
        return amount;
      case LedgerType.payment:
      case LedgerType.cancellation:
      case LedgerType.supplierPayment:
        return -amount;
    }
  }
}

/// Ledger entry paired with the running balance after it.
class LedgerLine {
  const LedgerLine(this.entry, this.balance);
  final LedgerEntry entry;
  final int balance;
}
