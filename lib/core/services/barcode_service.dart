import 'package:barcode/barcode.dart';

/// خدمة توليد الباركود (Code128) و رموز QR.
class BarcodeService {
  /// توليد SVG لباركود Code128.
  String generateCode128Svg(String data, {double width = 200, double height = 80}) {
    final bc = Barcode.code128();
    return bc.toSvg(data, width: width, height: height);
  }

  /// توليد رقم سيريال/باركود جديد بناءً على بادئة و رقم تسلسلي.
  String buildSerial({required String prefix, required int sequence}) {
    return '$prefix-${sequence.toString().padLeft(6, '0')}';
  }
}
