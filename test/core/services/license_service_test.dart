import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/services/license_service.dart';

void main() {
  group('LicenseService Tests', () {
    test('generateActivationCode should generate deterministic activation code for a given request code', () {
      const reqCode = 'ABCD-EF12-3456-7890';
      final actCode1 = LicenseService.generateActivationCode(reqCode);
      final actCode2 = LicenseService.generateActivationCode(reqCode);

      expect(actCode1, isNotEmpty);
      expect(actCode1.length, equals(19));
      expect(actCode1, equals(actCode2));
    });

    test('generateRandomCode should create formatted random code', () {
      final code = LicenseService.generateRandomCode();
      expect(code, isNotEmpty);
      expect(code.contains('-'), isTrue);
      expect(code.length, equals(19));
    });
  });
}
