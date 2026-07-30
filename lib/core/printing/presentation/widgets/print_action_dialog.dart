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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blueAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.print_rounded, color: Colors.blueAccent, size: 26),
          ),
          const SizedBox(width: 14),
          Text(
            'خيارات الطباعة والمعاينة',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 480, maxWidth: 540),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'اختر الطريقة المناسبة لمعالجة المستند / الفاتورة الآن:',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(height: 20),
            // Direct Print Button
            SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 2,
                ),
                icon: const Icon(Icons.flash_on_rounded, size: 22),
                label: const Text(
                  'طباعة مباشرة (Direct Print)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
                onPressed: () async {
                  if (_rememberChoice) {
                    await PrintPreferencesService.saveWorkflowMode(
                      PrintWorkflowMode.direct,
                    );
                  }
                  if (context.mounted) {
                    Navigator.pop(context, PrintActionChoice.direct);
                  }
                },
              ),
            ),
            const SizedBox(height: 12),
            // Preview Button
            SizedBox(
              height: 56,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: isDark ? Colors.white30 : Colors.black26,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.remove_red_eye_rounded, size: 22),
                label: Text(
                  'معاينة قبل الطباعة (WYSIWYG Preview)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                onPressed: () async {
                  if (_rememberChoice) {
                    await PrintPreferencesService.saveWorkflowMode(
                      PrintWorkflowMode.preview,
                    );
                  }
                  if (context.mounted) {
                    Navigator.pop(context, PrintActionChoice.preview);
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.grey.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: CheckboxListTile(
                title: Text(
                  'تذكر اختياري كوضع افتراضي لكافة عمليات الطباعة المستقبلية',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                value: _rememberChoice,
                onChanged: (val) => setState(() => _rememberChoice = val ?? false),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                controlAffinity: ListTileControlAffinity.leading,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
