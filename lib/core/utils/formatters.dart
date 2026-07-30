import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

/// أدوات تنسيق العملة و التاريخ و الهاتف حسب المعايير المصرية.
class Formatters {
  Formatters._();

  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'ar_EG', symbol: '', decimalDigits: 2);

  /// تنظيف النصوص الموجهة للـ PDF لمنع ظهور المربعات بسبب الرموز الخاصة
  static String sanitize(String input) {
    return input
        .replaceAll('\u202F', ' ') // Narrow No-Break Space
        .replaceAll('\u00A0', ' ') // No-Break Space
        .replaceAll('\u200F', '')  // Right-to-Left Mark
        .replaceAll('\u200E', '')  // Left-to-Right Mark
        .replaceAll('\uFEFF', '')  // Zero-width No-Break Space
        .trim();
  }

  /// تنسيق المبلغ بالجنيه المصري: 1,250.00 ج.م
  static String currency(num amount) {
    final formatted = _currency.format(amount);
    return sanitize('$formatted ${AppConstants.currencySymbol}');
  }

  /// تنسيق التاريخ: dd/MM/yyyy
  static String date(DateTime date) {
    return sanitize(DateFormat(AppConstants.dateFormat).format(date));
  }

  /// تنسيق التاريخ و الوقت.
  static String dateTime(DateTime date) {
    return sanitize(DateFormat(AppConstants.dateTimeFormat).format(date));
  }

  /// تنسيق رقم الهاتف المصري (11 رقم).
  static String phone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits;
  }
}
