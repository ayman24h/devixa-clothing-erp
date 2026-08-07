/// Input field validation helper methods.
class Validators {
  Validators._();

  /// Validates that a string field is not null or blank.
  static String? required(String? value, {String field = 'هذا الحقل'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field مطلوب';
    }
    return null;
  }

  /// Validates Egyptian mobile phone numbers (11 digits starting with 01).
  static String? egyptPhone(String? value) {
    if (value == null || value.isEmpty) return 'رقم الهاتف مطلوب';
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (!RegExp(r'^01[0125][0-9]{8}$').hasMatch(digits)) {
      return 'رقم هاتف غير صحيح (يجب أن يكون 11 رقم ويبدأ بـ 01)';
    }
    return null;
  }

  /// Validates optional Egyptian National ID (14 digits).
  static String? nationalId(String? value) {
    if (value == null || value.isEmpty) return null; // Optional
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 14) {
      return 'الرقم القومي يجب أن يكون 14 رقم';
    }
    return null;
  }

  /// Validates that an input string represents a non-negative number.
  static String? positiveNumber(String? value, {String field = 'القيمة'}) {
    if (value == null || value.isEmpty) return '$field مطلوبة';
    final n = num.tryParse(value);
    if (n == null) return '$field يجب أن تكون رقماً';
    if (n < 0) return '$field لا يمكن أن تكون سالبة';
    return null;
  }

  /// Validates minimum character length of an input string.
  static String? minLength(String? value, int min, {String field = 'الحقل'}) {
    if (value == null || value.length < min) {
      return '$field يجب أن يكون $min أحرف على الأقل';
    }
    return null;
  }
}

