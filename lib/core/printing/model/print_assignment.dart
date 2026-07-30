// ===========================================================================
// PrintAssignment — domain model of the DocumentType → Template + Printer link.
//
// One assignment per document type in the current version (global default:
// branchId == null && userId == null). The branch/user fields exist for future
// per-branch / per-user overrides and are unused for now.
// ===========================================================================

class PrintAssignment {
  const PrintAssignment({
    this.id,
    required this.documentType,
    this.printTemplateId,
    this.printerProfileId,
    this.branchId,
    this.userId,
    this.copies = 1,
    this.autoPrint = false,
    this.isActive = true,
  });

  final int? id;

  /// snake_case document-type token.
  final String documentType;

  /// Assigned template (null ⇒ use the default template for the type).
  final int? printTemplateId;

  /// Assigned printer profile (null ⇒ auto-resolve by capability/default).
  final int? printerProfileId;

  // ---- Future scope (currently always null for the global default) ----
  final int? branchId;
  final int? userId;

  final int copies;
  final bool autoPrint;
  final bool isActive;

  PrintAssignment copyWith({
    int? id,
    String? documentType,
    int? printTemplateId,
    int? printerProfileId,
    int? branchId,
    int? userId,
    int? copies,
    bool? autoPrint,
    bool? isActive,
  }) {
    return PrintAssignment(
      id: id ?? this.id,
      documentType: documentType ?? this.documentType,
      printTemplateId: printTemplateId ?? this.printTemplateId,
      printerProfileId: printerProfileId ?? this.printerProfileId,
      branchId: branchId ?? this.branchId,
      userId: userId ?? this.userId,
      copies: copies ?? this.copies,
      autoPrint: autoPrint ?? this.autoPrint,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() =>
      'PrintAssignment($documentType → tpl:$printTemplateId, prn:$printerProfileId)';
}
