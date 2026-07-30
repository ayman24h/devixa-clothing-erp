import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

/// أدوات تنسيق العملة و التاريخ و الهاتف حسب المعايير المصرية.
class Formatters {
  Formatters._();

  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'ar_EG', symbol: '', decimalDigits: 2);

  /// تنسيق المبلغ بالجنيه المصري: 1,250.00 ج.م
  static String currency(num amount) {
    return '${_currency.format(amount).trim()} ${AppConstants.currencySymbol}';
  }

  /// تنسيق التاريخ: dd/MM/yyyy
  static String date(DateTime date) {
    return DateFormat(AppConstants.dateFormat).format(date);
  }

  /// تنسيق التاريخ و الوقت.
  static String dateTime(DateTime date) {
    return DateFormat(AppConstants.dateTimeFormat).format(date);
  }

  /// تنسيق رقم الهاتف المصري (11 رقم).
  static String phone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits;
  }
}
