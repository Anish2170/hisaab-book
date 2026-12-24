import 'package:intl/intl.dart';

/// Currency and number formatting utilities for Indian Rupee
class CurrencyHelper {
  CurrencyHelper._();

  static final _indianFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final _indianFormatDecimal = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );


  /// Format as ₹1,23,456
  static String format(double amount) {
    return _indianFormat.format(amount);
  }

  /// Format as ₹1,23,456.78
  static String formatDecimal(double amount) {
    return _indianFormatDecimal.format(amount);
  }

  /// Format as ₹1.2L / ₹2.5Cr for large numbers (handles negatives)
  static String formatCompact(double amount) {
    final sign = amount < 0 ? '-' : '';
    final abs = amount.abs();
    if (abs >= 10000000) {
      return '₹$sign${(abs / 10000000).toStringAsFixed(1)}Cr';
    } else if (abs >= 100000) {
      return '₹$sign${(abs / 100000).toStringAsFixed(1)}L';
    } else if (abs >= 1000) {
      return '₹$sign${(abs / 1000).toStringAsFixed(1)}K';
    }
    return _indianFormat.format(amount);
  }

  /// Format without symbol: 1,23,456
  static String formatNumber(double amount) {
    return NumberFormat('#,##,###', 'en_IN').format(amount);
  }

  /// Parse a string to double (handles comma-separated)
  static double? parse(String text) {
    try {
      final cleaned = text.replaceAll('₹', '').replaceAll(',', '').trim();
      return double.tryParse(cleaned);
    } catch (_) {
      return null;
    }
  }
}
