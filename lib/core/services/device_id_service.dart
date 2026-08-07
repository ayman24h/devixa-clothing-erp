import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Unique hardware device identifier service for binding software license to physical machine.
class DeviceIdService {
  DeviceIdService._();

  static const _deviceIdKey = 'device_unique_id';
  static const _registeredDeviceKey = 'registered_device_id';

  /// Asynchronously queries native platform APIs to construct a persistent hardware device identifier.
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

  /// Registers current device identifier as the licensed hardware installation.
  static Future<void> registerCurrentDevice() async {
    final prefs = await SharedPreferences.getInstance();
    final deviceId = await getDeviceId();
    await prefs.setString(_registeredDeviceKey, deviceId);
    await prefs.setString(_deviceIdKey, deviceId);
  }

  /// Verifies whether the current device matches the registered license device ID.
  static Future<bool> isCurrentDeviceRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    final registeredId = prefs.getString(_registeredDeviceKey);
    if (registeredId == null || registeredId.isEmpty) {
      return false;
    }
    final currentId = await getDeviceId();
    return currentId == registeredId;
  }

  /// Checks if application activation has previously been completed on this machine.
  static Future<bool> isActivated() async {
    final prefs = await SharedPreferences.getInstance();
    final registeredId = prefs.getString(_registeredDeviceKey);
    return registeredId != null && registeredId.isNotEmpty;
  }

  /// Deactivates device registration to allow transfer to another hardware machine.
  static Future<void> deactivate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_registeredDeviceKey);
    await prefs.remove(_deviceIdKey);
  }
}

