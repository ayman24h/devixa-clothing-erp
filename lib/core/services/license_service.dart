import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'device_id_service.dart';

/// Software activation and licensing service linking application instance to hardware device.
///
/// License Workflow:
/// 1. On initial run, application generates a Request Code based on hardware device ID.
/// 2. License owner enters Request Code into generator tool to produce matching Activation Code.
/// 3. User inputs Activation Code into application UI.
/// 4. Service verifies code validity and registers local hardware device as licensed.
/// 5. Subsequent application launches verify active device ID against registered license token.
class LicenseService {
  LicenseService._();

  static const _licenseKey = 'app_license_key';
  static const _activationCodeKey = 'activation_code';
  static const _secretSeed = 'am_tech_erp_2024_license_secret';

  // ─── Request Code ────────────────────────────────────────

  /// Generates a Request Code derived from the local device hardware identifier.
  static Future<String> generateRequestCode() async {
    final deviceId = await DeviceIdService.getDeviceId();
    final bytes = utf8.encode('$_secretSeed::$deviceId');
    final hash = sha256.convert(bytes).toString();
    final short = hash.substring(0, 16).toUpperCase();
    return _formatCode(short, groupSize: 4);
  }

  // ─── Activation Code ──────────────────────────────────────

  /// Generates activation code matching given request code. Used by owner/developer tools.
  static String generateActivationCode(String requestCode) {
    final cleanCode = requestCode
        .replaceAll('-', '')
        .replaceAll(' ', '')
        .toUpperCase();
    final bytes = utf8.encode('$_secretSeed::activate::$cleanCode');
    final hash = sha256.convert(bytes).toString();
    final short = hash.substring(0, 16).toUpperCase();
    return _formatCode(short, groupSize: 4);
  }

  // ─── Code Validation ──────────────────────────────────────

  /// Validates input activation code against expected value for current request code.
  static Future<bool> validateActivationCode(String activationCode) async {
    final requestCode = await generateRequestCode();
    final expected = generateActivationCode(requestCode);
    final cleanInput = activationCode.replaceAll('-', '').replaceAll(' ', '');
    final cleanExpected = expected.replaceAll('-', '').replaceAll(' ', '');
    return cleanInput.toUpperCase() == cleanExpected;
  }

  // ─── Activation Execution ─────────────────────────────────

  /// Activates the software license on the current machine using [activationCode].
  static Future<bool> activate(String activationCode) async {
    final valid = await validateActivationCode(activationCode);
    if (!valid) return false;

    final prefs = await SharedPreferences.getInstance();
    final deviceId = await DeviceIdService.getDeviceId();

    await prefs.setString(_activationCodeKey, activationCode);
    await prefs.setString(_licenseKey, _generateLicenseToken(deviceId));
    await DeviceIdService.registerCurrentDevice();

    return true;
  }

  // ─── Startup Verification ─────────────────────────────────

  /// Performs complete license check verifying application activation on this device.
  static Future<bool> isLicensed() async {
    if (kIsWeb) return true;
    final prefs = await SharedPreferences.getInstance();
    final licenseToken = prefs.getString(_licenseKey);
    if (licenseToken == null || licenseToken.isEmpty) return false;

    final deviceId = await DeviceIdService.getDeviceId();
    final expectedToken = _generateLicenseToken(deviceId);
    return licenseToken == expectedToken;
  }

  // ─── Deactivation ─────────────────────────────────────────

  /// Deactivates license registration on current machine.
  static Future<void> deactivate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_licenseKey);
    await prefs.remove(_activationCodeKey);
    await DeviceIdService.deactivate();
  }

  // ─── Private Helpers ──────────────────────────────────────

  static String _generateLicenseToken(String deviceId) {
    final bytes = utf8.encode('$_secretSeed::license::$deviceId');
    return sha256.convert(bytes).toString();
  }

  static String _formatCode(String code, {int groupSize = 4}) {
    final buffer = StringBuffer();
    for (int i = 0; i < code.length; i++) {
      if (i > 0 && i % groupSize == 0) buffer.write('-');
      buffer.write(code[i]);
    }
    return buffer.toString();
  }

  /// Generates a formatted random code string.
  static String generateRandomCode({int length = 16}) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    final buffer = StringBuffer();
    for (int i = 0; i < length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write('-');
      buffer.write(chars[random.nextInt(chars.length)]);
    }
    return buffer.toString();
  }
}

