import 'package:shared_preferences/shared_preferences.dart';

/// Manages first-run initial setup completion state via SharedPreferences.
class FirstRunService {
  FirstRunService._();

  static const _key = 'is_first_run_completed';

  /// Checks if initial setup has been completed.
  static Future<bool> isFirstRunCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  /// Marks initial setup as completed.
  static Future<void> setFirstRunCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }

  /// Resets initial setup flag for testing or re-initialization.
  static Future<void> resetFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

