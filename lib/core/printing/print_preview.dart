import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

/// Shows a full-screen PDF preview dialog for the given [pw.Document].
/// If [format] is provided, it will be used as the initial page format.
Future<void> showPrintPreview(
  BuildContext context,
  pw.Document document, {
  PdfPageFormat? format,
  String? title,
}) async {
  await showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          AppBar(
            title: Text(title ?? 'معاينة الطباعة'),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          Expanded(
            child: PdfPreview(
              build: (PdfPageFormat _) async => document.save(),
              initialPageFormat: format ?? PdfPageFormat.a4,
              useActions: true,
            ),
          ),
        ],
      ),
    ),
  );
}
