// ===========================================================================
// TemplateManagerDialog — Manage ERP Print Templates.
//
// Features:
//   • List custom saved templates.
//   • Create, Duplicate, Rename, and Delete templates.
//   • Export templates to JSON files.
//   • Import templates from JSON files.
// ===========================================================================

import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../model/print_template_config.dart';

class TemplateManagerDialog extends StatefulWidget {
  const TemplateManagerDialog({
    super.key,
    required this.templates,
    required this.onSaveTemplate,
    required this.onDeleteTemplate,
    required this.onSelectTemplate,
  });

  final List<PrintTemplateConfig> templates;
  final Function(PrintTemplateConfig template) onSaveTemplate;
  final Function(int id) onDeleteTemplate;
  final Function(PrintTemplateConfig template) onSelectTemplate;

  static Future<void> show(
    BuildContext context, {
    required List<PrintTemplateConfig> templates,
    required Function(PrintTemplateConfig template) onSaveTemplate,
    required Function(int id) onDeleteTemplate,
    required Function(PrintTemplateConfig template) onSelectTemplate,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => TemplateManagerDialog(
        templates: templates,
        onSaveTemplate: onSaveTemplate,
        onDeleteTemplate: onDeleteTemplate,
        onSelectTemplate: onSelectTemplate,
      ),
    );
  }

  @override
  State<TemplateManagerDialog> createState() => _TemplateManagerDialogState();
}

class _TemplateManagerDialogState extends State<TemplateManagerDialog> {
  late List<PrintTemplateConfig> _list;

  @override
  void initState() {
    super.initState();
    _list = List.from(widget.templates);
  }

  void _exportJson(PrintTemplateConfig template) async {
    final raw = template.toRawJson();
    await Clipboard.setData(ClipboardData(text: raw));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم نسخ بيانات القالب "${template.name}" إلى الحافظة (JSON)',
        ),
      ),
    );
  }

  void _importJson() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (result != null && result.files.single.bytes != null) {
      try {
        final content = utf8.decode(result.files.single.bytes!);
        final template = PrintTemplateConfig.fromRawJson(content);
        widget.onSaveTemplate(template);
        setState(() {
          _list.add(template);
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم استيراد القالب "${template.name}" بنجاح!'),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل استيراد الملف: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _duplicate(PrintTemplateConfig template) {
    final dup = template.copyWith(
      id: DateTime.now().millisecondsSinceEpoch,
      name: '${template.name} (نسخة)',
      isDefault: false,
    );
    widget.onSaveTemplate(dup);
    setState(() {
      _list.add(dup);
    });
  }

  void _rename(PrintTemplateConfig template) {
    final controller = TextEditingController(text: template.name);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل اسم القالب'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'اسم القالب الجديد'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                final updated = template.copyWith(name: controller.text.trim());
                widget.onSaveTemplate(updated);
                setState(() {
                  final idx = _list.indexWhere((t) => t.id == template.id);
                  if (idx != -1) _list[idx] = updated;
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'إدارة قوالب الطباعة (Template Manager)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ElevatedButton.icon(
            onPressed: _importJson,
            icon: const Icon(Icons.file_upload_outlined, size: 18),
            label: const Text('استيراد JSON'),
          ),
        ],
      ),
      content: SizedBox(
        width: 600,
        height: 400,
        child: _list.isEmpty
            ? const Center(child: Text('لا توجد قوالب مخصصة محفوظة حالياً.'))
            : ListView.separated(
                itemCount: _list.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final t = _list[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(
                        context,
                      ).primaryColor.withAlpha(30),
                      child: Icon(
                        Icons.description_outlined,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    title: Text(
                      t.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'الورق: ${t.paperFormat.name} | الثيم: ${t.resolvedTheme.name}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.check_circle_outline,
                            color: Colors.green,
                          ),
                          tooltip: 'تطبيق القالب',
                          onPressed: () {
                            widget.onSelectTemplate(t);
                            Navigator.pop(context);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, color: Colors.blue),
                          tooltip: 'تكرار',
                          onPressed: () => _duplicate(t),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.orange),
                          tooltip: 'إعادة تسمية',
                          onPressed: () => _rename(t),
                        ),
                        IconButton(
                          icon: const Icon(Icons.code, color: Colors.purple),
                          tooltip: 'تصدير JSON',
                          onPressed: () => _exportJson(t),
                        ),
                        if (t.id != null)
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            tooltip: 'حذف',
                            onPressed: () {
                              widget.onDeleteTemplate(t.id!);
                              setState(() {
                                _list.removeAt(index);
                              });
                            },
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إغلاق'),
        ),
      ],
    );
  }
}
