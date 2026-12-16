import 'money.dart';

/// Reusable form validators. Each returns an error message or `null` when valid.
abstract final class Validators {
  /// The field must not be blank.
  static String? required(String? v, [String message = 'This field is required']) =>
      (v == null || v.trim().isEmpty) ? message : null;

  /// A 10 digit mobile number; spaces and symbols are ignored.
  static String? phone(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 'Please enter the mobile number';
    if (digits.length != 10) return 'Enter a 10 digit mobile number';
    return null;
  }

  /// Like [phone], but may be left empty.
  static String? optionalPhone(String? v) =>
      (v == null || v.trim().isEmpty) ? null : phone(v);

  /// The owner's password: at least 8 characters.
  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Please enter the password';
    if (v.length < 8) return 'Password must be at least 8 characters';
    return null;
  }

  /// A PIN is 4 to 6 digits.
  static String? pin(String? v) {
    if (v == null || v.isEmpty) return 'Please enter your PIN';
    if (!RegExp(r'^\d{4,6}$').hasMatch(v)) return 'PIN must be 4 to 6 digits';
    return null;
  }

  /// Optional; 15 letters or digits when given.
  static String? gstin(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return RegExp(r'^[0-9A-Z]{15}$').hasMatch(v.trim().toUpperCase()) ? null : 'GSTIN must be 15 characters';
  }

  /// Amount must be > 0 and, when [max] is given, not more than it.
  static String? Function(String?) amount({int? max, String maxMessage = 'Amount is more than the balance due'}) {
    return (v) {
      final n = Money.parse(v ?? '');
      if (n <= 0) return 'Please enter the amount';
      if (max != null && n > max) return maxMessage;
      return null;
    };
  }

  /// A number above zero, used for kilograms.
  static String? positiveNumber(String? v, [String message = 'Enter a number above 0']) {
    final n = num.tryParse((v ?? '').trim());
    return (n == null || n <= 0) ? message : null;
  }
}
