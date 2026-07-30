/// ثوابت عامة على مستوى التطبيق.
class AppConstants {
  AppConstants._();

  static const String appName = 'Devixa ERP System';
  static const String defaultCompanyName = 'Devixa ERP System';
  static const String appVersion = '1.0.0';
  static const String author = 'Ayman Mossad';

  static const String currencySymbol = 'ج.م';
  static const String currencyCode = 'EGP';
  static const String dateFormat = 'dd/MM/yyyy';
  static const String dateTimeFormat = 'dd/MM/yyyy hh:mm a';

  static const String defaultLocale = 'ar';

  // الفرع الرئيسي الافتراضي
  static const int mainBranchId = 1;

  // إعدادات المخزون
  static const int lowStockThreshold = 5;

  static String companyDisplayName(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? appName : trimmed;
  }
}
