/// Global application-level constants and static configuration settings.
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

  // Default main branch database identifier
  static const int mainBranchId = 1;

  // Inventory threshold for low stock alerts
  static const int lowStockThreshold = 5;

  /// Formats the company display name, falling back to [appName] if empty or null.
  static String companyDisplayName(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? appName : trimmed;
  }
}

