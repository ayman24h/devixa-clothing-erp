import 'package:shared_preferences/shared_preferences.dart';

/// خدمة إدارة علمة إكمال الإعداد الأولي للتطبيق.
/// تستخدم SharedPreferences لتخزين علمة تشير إلى أن المستخدم
/// قد أكمل الإعداد الأولي (تسجيل جديد أو استرجاع نسخة احتياطية).
class FirstRunService {
  FirstRunService._();

  static const _key = 'is_first_run_completed';

  /// التحقق ما إذا كان الإعداد الأولي قد اكتمل.
  static Future<bool> isFirstRunCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  /// تعليم الإعداد الأولي كمكتمل.
  static Future<void> setFirstRunCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }

  /// إعادة تعيين علمة الإعداد الأولي (للاختبارات أو إعادة الإعداد).
  static Future<void> resetFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
