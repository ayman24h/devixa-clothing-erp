import 'license_service.dart';

/// Developer/Owner utility helper for generating activation codes from client request codes.
class ActivationGenerator {
  /// Generates activation code matching given [requestCode].
  static String generateActivationCode(String requestCode) {
    return LicenseService.generateActivationCode(requestCode);
  }
}
