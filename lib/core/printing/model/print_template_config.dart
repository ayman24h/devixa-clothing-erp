// ===========================================================================
// PrintTemplateConfig — a resolved, immutable print-template configuration.
//
// This is the domain view of a PrintTemplates row AFTER its paper-size token
// has been resolved into a concrete PaperFormat (geometry). Renderers/pipeline
// consume this; they never read the raw DB row.
// ===========================================================================

import 'paper_format.dart';

class PrintTemplateConfig {
  const PrintTemplateConfig({
    this.id,
    required this.name,
    required this.documentType,
    required this.paperFormat,
    this.settingsJson,
    this.isDefault = false,
  });

  /// DB primary key (null for an in-memory fallback config).
  final int? id;

  final String name;

  /// snake_case document-type token (see document_type_token.dart).
  final String documentType;

  /// Resolved page geometry for this template.
  final PaperFormat paperFormat;

  /// Optional free-form JSON for future template layout options.
  final String? settingsJson;

  final bool isDefault;

  @override
  String toString() =>
      'PrintTemplateConfig($id, $name, $documentType, ${paperFormat.id})';
}
