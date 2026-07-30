// ===========================================================================
// TemplateResolver — resolves which PrintTemplateConfig to use for a document.
//
// Resolution order:
//   1. Explicitly assigned template id (from the PrintAssignment), if valid.
//   2. The default (or first active) template for the document type.
//   3. A caller-supplied built-in fallback (so printing works before any
//      template is configured).
//
// It contains NO printer knowledge and NO rendering — pure selection.
// ===========================================================================

import '../data/print_templates_repository.dart';
import '../model/print_template_config.dart';

class TemplateResolver {
  const TemplateResolver(this._templates);

  final PrintTemplatesRepository _templates;

  Future<PrintTemplateConfig> resolve({
    required String documentType,
    int? assignedTemplateId,
    required PrintTemplateConfig fallback,
  }) async {
    if (assignedTemplateId != null) {
      final byId = (await _templates.byId(assignedTemplateId)).dataOrNull;
      if (byId != null) return byId;
    }
    final def = (await _templates.defaultFor(documentType)).dataOrNull;
    if (def != null) return def;
    return fallback;
  }
}
