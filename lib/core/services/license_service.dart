import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'device_id_service.dart';

/// نظام التفعيل والترخيص — يربط التطبيق بجهاز محدد بكود تفعيل.
///
/// آلية العمل:
/// 1. عند أول تشغيل، التطبيق يولّد "كود طلب" (Request Code) من معرف الجهاز.
/// 2. المالك/المطور يدخل كود الطلب في أداة التوليد للحصول على "كود التفعيل".
/// 3. المستخدم يدخل كود التفعيل في التطبيق.
/// 4. التطبيق يتحقق من الكود ويسجّل الجهاز كمرخص.
/// 5. عند أي تشغيل لاحق، التطبيق يتحقق أن الجهاز هو نفسه المرخص.
/// 6. لو التطبيق اتنقل لجهاز تاني، معرف الجهاز هيتغير → التطبيق يقفل.
class LicenseService {
  LicenseService._();

  static const _licenseKey = 'app_license_key';
  static const _activationCodeKey = 'activation_code';
  static const _secretSeed = 'am_tech_erp_2024_license_secret';

  // ─── كود الطلب (Request Code) ───────────────────────────

  /// توليد كود الطلب من معرف الجهاز الحالي.
  /// هذا الكود يُرسل للمطور/المالك للحصول على كود التفعيل.
  static Future<String> generateRequestCode() async {
    final deviceId = await DeviceIdService.getDeviceId();
    final bytes = utf8.encode('$_secretSeed::$deviceId');
    final hash = sha256.convert(bytes).toString();
    // نأخذ أول 16 حرف ونقسمها لمجموعات أسهل للقراءة
    final short = hash.substring(0, 16).toUpperCase();
    return _formatCode(short, groupSize: 4);
  }

  // ─── كود التفعيل (Activation Code) ──────────────────────

  /// توليد كود التفعيل من كود الطلب.
  /// **هذه الدالة تُستخدم فقط من قبل المطور/المالك**.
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

  // ─── التحقق من كود التفعيل ──────────────────────────────

  /// التحقق من أن كود التفعيل صحيح لكود الطلب الحالي.
  static Future<bool> validateActivationCode(String activationCode) async {
    final requestCode = await generateRequestCode();
    final expected = generateActivationCode(requestCode);
    final cleanInput = activationCode.replaceAll('-', '').replaceAll(' ', '');
    final cleanExpected = expected.replaceAll('-', '').replaceAll(' ', '');
    return cleanInput.toUpperCase() == cleanExpected;
  }

  // ─── تفعيل التطبيق ──────────────────────────────────────

  /// تفعيل التطبيق على الجهاز الحالي باستخدام كود التفعيل.
  /// ترجع true لو التفعيل نجح.
  static Future<bool> activate(String activationCode) async {
    final valid = await validateActivationCode(activationCode);
    if (!valid) return false;

    final prefs = await SharedPreferences.getInstance();
    final deviceId = await DeviceIdService.getDeviceId();

    // تخزين كود التفعيل + معرف الجهاز المرخص
    await prefs.setString(_activationCodeKey, activationCode);
    await prefs.setString(_licenseKey, _generateLicenseToken(deviceId));
    await DeviceIdService.registerCurrentDevice();

    return true;
  }

  // ─── التحقق من الترخيص عند التشغيل ──────────────────────

  /// التحقق الكامل: هل التطبيق مفعّل على هذا الجهاز؟
  /// تستخدم عند بداية تشغيل التطبيق.
  static Future<bool> isLicensed() async {
    final prefs = await SharedPreferences.getInstance();
    final licenseToken = prefs.getString(_licenseKey);
    if (licenseToken == null || licenseToken.isEmpty) return false;

    final deviceId = await DeviceIdService.getDeviceId();
    final expectedToken = _generateLicenseToken(deviceId);
    return licenseToken == expectedToken;
  }

  // ─── إلغاء التفعيل ──────────────────────────────────────

  /// إلغاء تفعيل التطبيق على هذا الجهاز.
  static Future<void> deactivate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_licenseKey);
    await prefs.remove(_activationCodeKey);
    await DeviceIdService.deactivate();
  }

  // ─── أدوات مساعدة ───────────────────────────────────────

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

  /// توليد كود تفعيل عشوائي (بديل: كود ثابت يحدده المالك يدوياً).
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

/// كلاس توليد التفعيل لاستخدامه من قبل المطور/المالك
class ActivationGenerator {
  static String generateActivationCode(String requestCode) {
    return LicenseService.generateActivationCode(requestCode);
  }
}
