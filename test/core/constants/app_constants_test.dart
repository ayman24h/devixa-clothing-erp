import 'package:devixa_erp_system/core/constants/app_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConstants.companyDisplayName', () {
    test('returns the provided company name when it is not empty', () {
      expect(AppConstants.companyDisplayName('متجر أبو علي'), 'متجر أبو علي');
    });

    test('falls back to a generic name when the value is empty', () {
      expect(AppConstants.companyDisplayName('   '), AppConstants.appName);
      expect(AppConstants.companyDisplayName(null), AppConstants.appName);
    });
  });
}
