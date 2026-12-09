/// Indian-rupee formatting helpers (lakh/crore grouping). Amounts are whole rupees.
abstract final class Money {
  /// `1234567` -> `12,34,567`
  static String format(num value) {
    final n = value.round();
    final neg = n < 0;
    final s = n.abs().toString();
    if (s.length <= 3) return neg ? '-$s' : s;
    var rest = s.substring(0, s.length - 3);
    final last3 = s.substring(s.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${neg ? '-' : ''}${groups.join(',')},$last3';
  }

  /// `₹12,34,567`
  static String rupees(num value) => '₹${format(value)}';

  /// `+₹1,20,000` / `−₹68,000` (uses the typographic minus from the design).
  static String signed(num value, {required bool incoming}) =>
      '${incoming ? '+' : '−'}₹${format(value.abs())}';

  /// Parses user input such as `1,20,000` or `₹ 4500` to whole rupees. Returns 0 when empty.
  static int parse(String input) => int.tryParse(input.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Quantity without trailing `.0`.
  static String qty(num q) => q == q.roundToDouble() ? q.round().toString() : q.toString();
}
