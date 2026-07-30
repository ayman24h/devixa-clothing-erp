// ===========================================================================
// DocumentRenderer — a renderer turns typed document data + a RenderSpec into
// a finished, correctly-sized pw.Document. One renderer per document type.
//
// Renderers know NOTHING about printers. They only know geometry (via
// RenderSpec.paperFormat) and content. This is the Template Engine's output.
// ===========================================================================

import 'package:pdf/widgets.dart' as pw;

import 'render_spec.dart';

abstract class DocumentRenderer<T> {
  const DocumentRenderer();

  /// Render [data] onto the paper described by [spec].
  Future<pw.Document> render(T data, RenderSpec spec);
}
