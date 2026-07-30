// ===========================================================================
// PdfGenerator — finalizes a pw.Document to bytes. Single responsibility:
// serialization. Kept separate so the byte-producing step can later add
// validation/compression without touching renderers or the adapter.
// ===========================================================================

import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

class PdfGenerator {
  const PdfGenerator();

  Future<Uint8List> toBytes(pw.Document document) => document.save();
}
