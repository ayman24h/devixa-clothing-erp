import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../domain/entities/settings_entities.dart';
import '../../providers/settings_providers.dart';
import '../settings_common.dart';

const _docTypes = <String>[
  'sales_invoice',
  'installment_receipt',
  'customer_statement',
  'barcode_label',
];

const _paperSizes = <String>[
  'receipt_80',
  'receipt_58',
  'a4',
  'a5',
  'label_50x40',
  'label_40x30',
  'label_60x40',
  'label_100x150',
  'custom',
];

/// حوار إنشاء/تعديل قالب طباعة. يعيد true عند الحفظ.
class TemplateFormDialog extends ConsumerStatefulWidget {
  const TemplateFormDialog({super.key, this.existing});
  final PrintTemplateEntity? existing;

  @override
  ConsumerState<TemplateFormDialog> createState() => _TemplateFormDialogState();
}

class _TemplateFormDialogState extends ConsumerState<TemplateFormDialog> {
  late final TextEditingController _name;
  late String _documentType;
  late String _paperSize;
  late double _margin;
  late bool _isActive;
  late bool _isDefault;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _documentType = e?.documentType ?? _docTypes.first;
    _paperSize = e?.paperSize ?? 'receipt_80';
    _margin = e?.margin ?? 3.0;
    _isActive = e?.isActive ?? true;
    _isDefault = e?.isDefault ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل اسم القالب')),
      );
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(settingsRepositoryProvider);
    final existing = widget.existing;
    final entity = PrintTemplateEntity(
      id: existing?.id,
      name: _name.text.trim(),
      templateKey: existing?.templateKey ??
          '${_documentType}_${DateTime.now().millisecondsSinceEpoch}',
      documentType: _documentType,
      paperSize: _paperSize,
      margin: _margin,
      isActive: _isActive,
      isDefault: _isDefault,
    );

    bool ok;
    int? savedId = existing?.id;
    if (existing == null) {
      final res = await repo.addPrintTemplate(entity);
      ok = res.isSuccess;
      savedId = res.dataOrNull;
    } else {
      final res = await repo.updatePrintTemplate(entity);
      ok = res.isSuccess;
    }

    if (_isDefault && ok && savedId != null) {
      await repo.setDefaultPrintTemplate(savedId, _documentType);
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('فشل حفظ القالب'), backgroundColor: AppColors.danger),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'قالب جديد' : 'تعديل القالب'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'اسم القالب',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _documentType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'نوع المستند',
                  isDense: true,
                ),
                items: _docTypes
                    .map((t) => DropdownMenuItem(
                        value: t, child: Text(documentTypeLabelAr(t))))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _documentType = v ?? _docTypes.first),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _paperSize,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'حجم الورق',
                  isDense: true,
                ),
                items: _paperSizes
                    .map((t) => DropdownMenuItem(
                        value: t, child: Text(paperSizeLabelAr(t))))
                    .toList(),
                onChanged: (v) => setState(() => _paperSize = v ?? 'receipt_80'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: _margin.toString(),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'الهامش (mm)',
                  isDense: true,
                ),
                onChanged: (v) => _margin = double.tryParse(v) ?? _margin,
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('نشط'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('القالب الافتراضي لهذا النوع'),
                value: _isDefault,
                onChanged: (v) => setState(() => _isDefault = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('حفظ'),
        ),
      ],
    );
  }
}
