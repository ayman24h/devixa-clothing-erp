// ===========================================================================
// PrintJob — one immutable unit of print work: the finished bytes, the target
// profile, the media format hint, a name and a destination. Produced by
// PrintManager, consumed by the PrinterAdapter.
// ===========================================================================

import 'dart:typed_data';

import 'package:pdf/pdf.dart';

import '../model/printer_profile.dart';
import '../printer/print_types.dart';

class PrintJob {
  const PrintJob({
    required this.profile,
    required this.bytes,
    required this.format,
    required this.name,
    this.destination = PrintDestination.directPrint,
  });

  final PrinterProfile profile;
  final Uint8List bytes;
  final PdfPageFormat format;
  final String name;
  final PrintDestination destination;
}
