import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// موفر حالة الثيم (Light / Dark Mode) باستخدام Provider.
class ThemeProvider extends ChangeNotifier {
  static const String _themePrefKey = 'app_theme_mode';

  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  ThemeProvider() {
    _loadTheme();
  }

  /// تحميل الثيم المحفوظ من SharedPreferences عند بدء التشغيل
  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_themePrefKey);
      if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (savedTheme == 'light') {
        _themeMode = ThemeMode.light;
      } else {
        _themeMode = ThemeMode.light;
      }
      notifyListeners();
    } catch (_) {
      // في حالة حدوث خطأ استمر بالثيم الفاتح الافتراضي
    }
  }

  /// التبديل بين الوضع الفاتح والداكن
  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.dark) {
      await setThemeMode(ThemeMode.light);
    } else {
      await setThemeMode(ThemeMode.dark);
    }
  }

  /// ضبط وضع الثيم بشكل مباشر وحفظه
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themePrefKey, mode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {}
  }
}
