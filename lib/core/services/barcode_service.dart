import 'package:barcode/barcode.dart';

/// Barcode and QR code generation service using Code128 encoding.
class BarcodeService {
  /// Generates SVG vector string for Code128 barcode format.
  String generateCode128Svg(String data, {double width = 200, double height = 80}) {
    final bc = Barcode.code128();
    return bc.toSvg(data, width: width, height: height);
  }

  /// Builds a formatted serial number string from prefix and sequence integer.
  String buildSerial({required String prefix, required int sequence}) {
    return '$prefix-${sequence.toString().padLeft(6, '0')}';
  }
}

