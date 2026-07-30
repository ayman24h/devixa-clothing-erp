// ===========================================================================
// PrinterCapabilities — what a printer profile is *allowed* to do.
//
// This is the ONLY mechanism used to decide routing. Business logic asks
// "does this profile support barcodes?" — never "is this a Zebra?". Adding a
// new printer is a data change (a new profile), not a code change.
// ===========================================================================

class PrinterCapabilities {
  const PrinterCapabilities({
    this.receiptSupported = false,
    this.invoiceSupported = false,
    this.barcodeSupported = false,
    this.statementSupported = false,
    this.autoCutSupported = false,
  });

  final bool receiptSupported;
  final bool invoiceSupported;
  final bool barcodeSupported;
  final bool statementSupported;
  final bool autoCutSupported;

  PrinterCapabilities copyWith({
    bool? receiptSupported,
    bool? invoiceSupported,
    bool? barcodeSupported,
    bool? statementSupported,
    bool? autoCutSupported,
  }) {
    return PrinterCapabilities(
      receiptSupported: receiptSupported ?? this.receiptSupported,
      invoiceSupported: invoiceSupported ?? this.invoiceSupported,
      barcodeSupported: barcodeSupported ?? this.barcodeSupported,
      statementSupported: statementSupported ?? this.statementSupported,
      autoCutSupported: autoCutSupported ?? this.autoCutSupported,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrinterCapabilities &&
      other.receiptSupported == receiptSupported &&
      other.invoiceSupported == invoiceSupported &&
      other.barcodeSupported == barcodeSupported &&
      other.statementSupported == statementSupported &&
      other.autoCutSupported == autoCutSupported;

  @override
  int get hashCode => Object.hash(
        receiptSupported,
        invoiceSupported,
        barcodeSupported,
        statementSupported,
        autoCutSupported,
      );
}
