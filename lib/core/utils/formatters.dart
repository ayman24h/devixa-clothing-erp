import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

/// Formatting utilities for currency, date/time, and phone numbers.
class Formatters {
  Formatters._();

  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'ar_EG', symbol: '', decimalDigits: 2);

  /// Sanitizes text strings for PDF generation to eliminate unsupported Unicode control characters.
  static String sanitize(String input) {
    return input
        .replaceAll('\u202F', ' ') // Narrow No-Break Space
        .replaceAll('\u00A0', ' ') // No-Break Space
        .replaceAll('\u200F', '')  // Right-to-Left Mark
        .replaceAll('\u200E', '')  // Left-to-Right Mark
        .replaceAll('\uFEFF', '')  // Zero-width No-Break Space
        .trim();
  }

  /// Formats monetary amount to Egyptian Pounds representation: `1,250.00 ج.م`.
  static String currency(num amount) {
    final formatted = _currency.format(amount);
    return sanitize('$formatted ${AppConstants.currencySymbol}');
  }

  /// Formats date to `dd/MM/yyyy` format string.
  static String date(DateTime date) {
    return sanitize(DateFormat(AppConstants.dateFormat).format(date));
  }

  /// Formats date and time to `dd/MM/yyyy hh:mm a` format string.
  static String dateTime(DateTime date) {
    return sanitize(DateFormat(AppConstants.dateTimeFormat).format(date));
  }

  /// Extracts numeric digits from phone number strings.
  static String phone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits;
  }
}

