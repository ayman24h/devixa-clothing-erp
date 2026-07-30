import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة للحصول على معرف فريد للجهاز وربط التطبيق به.
///
/// تستخدم:
/// - Android: Android ID (معرف فريد لكل جهاز)
/// - iOS: identifierForVendor
/// - ويندوز/ماك/لينكس: معرف الجهاز من النظام
class DeviceIdService {
  DeviceIdService._();

  static const _deviceIdKey = 'device_unique_id';
  static const _registeredDeviceKey = 'registered_device_id';

  /// الحصول على معرف الجهاز الحالي.
  static Future<String> getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      return 'android_${androidInfo.id}_${androidInfo.model}';
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return 'ios_${iosInfo.identifierForVendor ?? 'unknown'}';
    } else if (Platform.isWindows) {
      final windowsInfo = await deviceInfo.windowsInfo;
      return 'windows_${windowsInfo.deviceId}';
    } else if (Platform.isMacOS) {
      final macInfo = await deviceInfo.macOsInfo;
      return 'mac_${macInfo.systemGUID}';
    } else if (Platform.isLinux) {
      final linuxInfo = await deviceInfo.linuxInfo;
      return 'linux_${linuxInfo.machineId ?? 'unknown'}';
    }
    return 'unknown_device';
  }

  /// تسجيل معرف الجهاز الحالي كجهاز مرخص.
  /// يتم استدعاؤها عند التفعيل الأول.
  static Future<void> registerCurrentDevice() async {
    final prefs = await SharedPreferences.getInstance();
    final deviceId = await getDeviceId();
    await prefs.setString(_registeredDeviceKey, deviceId);
    await prefs.setString(_deviceIdKey, deviceId);
  }

  /// التحقق هل الجهاز الحالي هو الجهاز المرخص.
  static Future<bool> isCurrentDeviceRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    final registeredId = prefs.getString(_registeredDeviceKey);
    if (registeredId == null || registeredId.isEmpty) {
      return false; // لم يتم التسجيل بعد
    }
    final currentId = await getDeviceId();
    return currentId == registeredId;
  }

  /// هل تم تفعيل التطبيق على هذا الجهاز من قبل؟
  static Future<bool> isActivated() async {
    final prefs = await SharedPreferences.getInstance();
    final registeredId = prefs.getString(_registeredDeviceKey);
    return registeredId != null && registeredId.isNotEmpty;
  }

  /// إلغاء التفعيل (لإعادة التفعيل على جهاز جديد).
  static Future<void> deactivate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_registeredDeviceKey);
    await prefs.remove(_deviceIdKey);
  }
}
