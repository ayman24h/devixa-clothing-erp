// ===========================================================================
// PrintActionDialog — Prompt Dialog for Quick Direct Print vs WYSIWYG Preview.
//
// Offers the user the option to:
//   1. ⚡ Print Directly to printer using default preferences.
//   2. 👁️ Open Live WYSIWYG Preview Dialog.
//   3. Save choice as default workflow mode.
// ===========================================================================

import 'package:flutter/material.dart';

import '../../data/print_preferences_service.dart';

enum PrintActionChoice {
  direct,
  preview,
}

class PrintActionDialog extends StatefulWidget {
  const PrintActionDialog({super.key});

  static Future<PrintActionChoice?> show(BuildContext context) async {
    return showDialog<PrintActionChoice>(
      context: context,
      builder: (context) => const PrintActionDialog(),
    );
  }

  @override
  State<PrintActionDialog> createState() => _PrintActionDialogState();
}

class _PrintActionDialogState extends State<PrintActionDialog> {
  bool _rememberChoice = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.print, color: Colors.blueAccent),
          SizedBox(width: 8),
          Text('خيارات الطباعة', style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('كيف ترغب في تنفيذ أمر الطباعة؟'),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.flash_on),
            label: const Text('طباعة مباشرة (Direct Print)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            onPressed: () async {
              if (_rememberChoice) {
                await PrintPreferencesService.saveWorkflowMode(PrintWorkflowMode.direct);
              }
              if (context.mounted) Navigator.pop(context, PrintActionChoice.direct);
            },
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.remove_red_eye),
            label: const Text('معاينة قبل الطباعة (Preview)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            onPressed: () async {
              if (_rememberChoice) {
                await PrintPreferencesService.saveWorkflowMode(PrintWorkflowMode.preview);
              }
              if (context.mounted) Navigator.pop(context, PrintActionChoice.preview);
            },
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            title: const Text('تذكر اختياري لاحقاً', style: TextStyle(fontSize: 14)),
            value: _rememberChoice,
            onChanged: (val) => setState(() => _rememberChoice = val ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
    );
  }
}
