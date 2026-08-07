import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/services/activation_generator.dart';

void main() {
  group('ActivationGenerator Tests', () {
    test('generateActivationCode should generate code from request code', () {
      const requestCode = '1234-5678-ABCD-EFGH';
      final activationCode = ActivationGenerator.generateActivationCode(requestCode);

      expect(activationCode, isNotEmpty);
      expect(activationCode.contains('-'), isTrue);
    });
  });
}
