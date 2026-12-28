import 'package:intl/intl.dart';

class AppFormatters {
  static String currency(double amount, {int? decimals}) {
    final d = decimals ?? (amount % 1 == 0 ? 0 : 2);
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: d,
    ).format(amount);
  }

  static String currencyFixed(double amount) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(amount);
  }

  static String currencyPdf(double amount, {int? decimals}) {
    final d = decimals ?? (amount % 1 == 0 ? 0 : 2);
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: 'Rs. ',
      decimalDigits: d,
    ).format(amount);
  }

  /// Smart multi-token search: every whitespace-separated word in [query]
  /// must appear in at least one of [fields].
  /// Example: query "nitin axis" matches holder="NITIN SAHU", bank="AXIS".
  static bool matchesMultiToken(String query, List<String?> fields) {
    final trimmed = query.toLowerCase().trim();
    if (trimmed.isEmpty) return true;

    final tokens = trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    final normalizedFields = fields
        .where((f) => f != null && f.isNotEmpty)
        .map((f) => f!.toLowerCase())
        .toList();

    for (final token in tokens) {
      final matched = normalizedFields.any((field) => field.contains(token));
      if (!matched) return false;
    }
    return true;
  }

  static String maskedCardNumber(String cardNumber) {
    final digits = cardNumber.replaceAll(RegExp(r'\s+'), '');
    if (digits.length < 4) return '••••';
    return 'XXXX XXXX XXXX ${digits.substring(digits.length - 4)}';
  }
}
