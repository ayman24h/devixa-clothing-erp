import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/printing/model/paper_format.dart';
import '../../../../../core/printing/model/paper_formats_catalog.dart';
import '../../../../../core/printing/model/printer_capabilities.dart';
import '../../../../../core/printing/model/printer_profile.dart';
import '../../providers/printing_providers.dart';
import '../settings_common.dart';

/// حوار إنشاء/تعديل ملف تعريف طابعة. يعيد true عند الحفظ.
class PrinterFormDialog extends ConsumerStatefulWidget {
  const PrinterFormDialog({super.key, this.existing});
  final PrinterProfile? existing;

  @override
  ConsumerState<PrinterFormDialog> createState() => _PrinterFormDialogState();
}

class _PrinterFormDialogState extends ConsumerState<PrinterFormDialog> {
  late final TextEditingController _name;
  String? _printerName;
  late String _paperFormatId;
  late int _dpi;
  late int _copies;
  late bool _invoice;
  late bool _receipt;
  late bool _barcode;
  late bool _statement;
  late bool _autoCut;
  late bool _isDefault;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _printerName = e?.printerName.isNotEmpty == true ? e!.printerName : null;
    _paperFormatId = e?.paperFormat.id ?? PaperFormatsCatalog.receipt80.id;
    _dpi = e?.dpi ?? 203;
    _copies = e?.copies ?? 1;
    _invoice = e?.capabilities.invoiceSupported ?? true;
    _receipt = e?.capabilities.receiptSupported ?? true;
    _barcode = e?.capabilities.barcodeSupported ?? false;
    _statement = e?.capabilities.statementSupported ?? false;
    _autoCut = e?.capabilities.autoCutSupported ?? false;
    _isDefault = e?.isDefault ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _printerName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل اسم الملف واختر طابعة')),
      );
      return;
    }
    setState(() => _saving = true);
    final PaperFormat paper =
        PaperFormatsCatalog.byId(_paperFormatId) ?? PaperFormatsCatalog.receipt80;
    final profile = (widget.existing ??
            PrinterProfile(
              name: '',
              printerName: '',
              paperFormat: paper,
            ))
        .copyWith(
      name: _name.text.trim(),
      printerName: _printerName,
      paperFormat: paper,
      dpi: _dpi,
      copies: _copies,
      isDefault: _isDefault,
      capabilities: PrinterCapabilities(
        invoiceSupported: _invoice,
        receiptSupported: _receipt,
        barcodeSupported: _barcode,
        statementSupported: _statement,
        autoCutSupported: _autoCut,
      ),
    );

    final repo = ref.read(printerProfilesRepoProvider);
    bool ok;
    int? savedId = widget.existing?.id;
    if (widget.existing == null) {
      final res = await repo.add(profile);
      ok = res.isSuccess;
      savedId = res.dataOrNull;
    } else {
      final res = await repo.update(profile);
      ok = res.isSuccess;
    }

    if (_isDefault && savedId != null && ok) {
      await repo.setDefault(savedId);
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('فشل حفظ الطابعة'), backgroundColor: AppColors.danger),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final printers = ref.watch(installedPrintersProvider);
    return AlertDialog(
      title: Text(widget.existing == null ? 'طابعة جديدة' : 'تعديل الطابعة'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'اسم الملف (مثال: طابعة الكاشير 80مم)',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              printers.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('تعذّر جلب الطابعات: $e',
                    style: const TextStyle(color: AppColors.danger)),
                data: (list) {
                  final names = list.map((p) => p.name).toList();
                  if (_printerName != null && !names.contains(_printerName)) {
                    names.insert(0, _printerName!);
                  }
                  return DropdownButtonFormField<String>(
                    value: _printerName,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'الطابعة المثبّتة على ويندوز',
                      isDense: true,
                    ),
                    items: names
                        .map((n) =>
                            DropdownMenuItem(value: n, child: Text(n)))
                        .toList(),
                    onChanged: (v) => setState(() => _printerName = v),
                  );
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _paperFormatId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'حجم الورق',
                  isDense: true,
                ),
                items: PaperFormatsCatalog.all
                    .map((f) => DropdownMenuItem(
                        value: f.id, child: Text(paperSizeLabelAr(f.id))))
                    .toList(),
                onChanged: (v) => setState(
                    () => _paperFormatId = v ?? PaperFormatsCatalog.receipt80.id),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _NumberField(
                      label: 'DPI',
                      value: _dpi,
                      onChanged: (v) => _dpi = v,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _NumberField(
                      label: 'عدد النسخ',
                      value: _copies,
                      min: 1,
                      onChanged: (v) => _copies = v,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text('القدرات المدعومة',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
              ),
              _cap('فواتير', _invoice, (v) => setState(() => _invoice = v)),
              _cap('إيصالات', _receipt, (v) => setState(() => _receipt = v)),
              _cap('باركود', _barcode, (v) => setState(() => _barcode = v)),
              _cap('كشوف حساب', _statement,
                  (v) => setState(() => _statement = v)),
              _cap('قص تلقائي', _autoCut, (v) => setState(() => _autoCut = v)),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('تعيين كطابعة افتراضية'),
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

  Widget _cap(String label, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
  });
  final String label;
  final int value;
  final int min;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value.toString(),
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, isDense: true),
      onChanged: (v) {
        final parsed = int.tryParse(v) ?? min;
        onChanged(parsed < min ? min : parsed);
      },
    );
  }
}
