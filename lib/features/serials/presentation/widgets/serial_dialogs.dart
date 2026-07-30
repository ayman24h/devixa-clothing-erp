import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/printing/print_data_models.dart';
import '../../../../core/printing/manager/print_manager.dart';
import '../../../../core/printing/printer/print_types.dart';
import '../../../../database/app_database.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../providers/serials_providers.dart';

/// طباعة ملصقات باركود لقائمة سيريالات.
Future<void> printBarcodesFor(
  List<({String serial, String product})> items, [
  BuildContext? context,
]) async {
  if (items.isEmpty) return;
  final labels = items
      .map(
        (it) => BarcodeLabelData(productName: it.product, barcode: it.serial),
      )
      .toList();
  final manager = sl<PrintManager>();
  final result = await manager.printLabels(labels, context: context);
  if (!result.success && context == null) {
    await manager.printLabels(labels, destination: PrintDestination.share);
  }
}

/// حوار توليد دفعة سيريالات + طباعة كل الباركود بعد التوليد.
class GenerateSerialsDialog extends ConsumerStatefulWidget {
  const GenerateSerialsDialog({super.key});
  @override
  ConsumerState<GenerateSerialsDialog> createState() =>
      _GenerateSerialsDialogState();
}

class _GenerateSerialsDialogState extends ConsumerState<GenerateSerialsDialog> {
  int? _productId;
  String _productName = '';
  final _qty = TextEditingController(text: '100');
  final _prefix = TextEditingController(text: 'SN');
  bool _busy = false;
  List<String> _generated = [];

  @override
  void dispose() {
    _qty.dispose();
    _prefix.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_productId == null) return;
    setState(() => _busy = true);
    final repo = ref.read(serialsRepositoryProvider);
    final branchId = ref.read(authControllerProvider).user?.branchId;
    final res = await repo.generate(
      productId: _productId!,
      quantity: int.tryParse(_qty.text) ?? 0,
      prefix: _prefix.text,
      branchId: branchId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    res.when(
      success: (serials) {
        ref.invalidate(serialsListProvider);
        ref.invalidate(serialStatusCountsProvider);
        setState(() => _generated = serials);
      },
      failure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
      ),
    );
  }

  Future<void> _printAll() async {
    if (_generated.isEmpty) return;
    setState(() => _busy = true);
    try {
      await printBarcodesFor(
        _generated.map((s) => (serial: s, product: _productName)).toList(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل الطباعة: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(serialsProductsProvider);
    final done = _generated.isNotEmpty;
    return AlertDialog(
      title: Text(done ? 'تم التوليد' : 'توليد سيريالات'),
      content: SizedBox(
        width: 440,
        child: done
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'تم توليد ${_generated.length} سيريال للمنتج «$_productName»',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'من ${_generated.first} إلى ${_generated.last}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  products.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text('$e'),
                    data: (list) => DropdownButtonFormField<int>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'المنتج',
                        isDense: true,
                      ),
                      items: list
                          .map(
                            (p) => DropdownMenuItem(
                              value: p.id,
                              child: Text('${p.name} (${p.code})'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        setState(() {
                          _productId = v;
                          final prod = list.firstWhere((e) => e.id == v);
                          _productName = prod.name;
                          _prefix.text = prod.code;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'الكمية',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _prefix,
                    decoration: const InputDecoration(
                      labelText: 'بادئة السيريال',
                      isDense: true,
                    ),
                  ),
                ],
              ),
      ),
      actions: done
          ? [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('إغلاق'),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : _printAll,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.print),
                label: const Text('طباعة كل الباركود'),
              ),
            ]
          : [
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: (_busy || _productId == null) ? null : _generate,
                child: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('توليد'),
              ),
            ],
    );
  }
}

/// حوار مسح سيريالات المورد بقارئ الباركود (مسح متتابع).
class ScanSerialsDialog extends ConsumerStatefulWidget {
  const ScanSerialsDialog({super.key});
  @override
  ConsumerState<ScanSerialsDialog> createState() => _ScanSerialsDialogState();
}

class _ScanSerialsDialogState extends ConsumerState<ScanSerialsDialog> {
  int? _productId;
  String _productName = '';
  final _qty = TextEditingController(text: '10');
  final _scan = TextEditingController();
  final _scanFocus = FocusNode();
  final List<String> _serials = [];
  bool _busy = false;

  int get _required => int.tryParse(_qty.text) ?? 0;
  bool get _complete => _required > 0 && _serials.length == _required;

  @override
  void dispose() {
    _qty.dispose();
    _scan.dispose();
    _scanFocus.dispose();
    super.dispose();
  }

  Future<void> _onScan() async {
    final code = _scan.text.trim();
    _scan.clear();
    _scanFocus.requestFocus(); // إعادة التركيز للمسح المتتابع
    if (code.isEmpty) return;
    if (_required > 0 && _serials.length >= _required) {
      _msg('تم مسح العدد المطلوب بالكامل', error: true);
      return;
    }
    // منع التكرار داخل الجلسة
    if (_serials.contains(code)) {
      _msg('السيريال «$code» ممسوح بالفعل', error: true);
      return;
    }
    // منع التكرار في قاعدة البيانات
    final exists = await ref.read(serialsRepositoryProvider).serialExists(code);
    if (!mounted) return;
    if (exists) {
      _msg('السيريال «$code» موجود مسبقاً في المخزون', error: true);
      return;
    }
    setState(() => _serials.add(code));
  }

  void _msg(String m, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(m),
        duration: const Duration(seconds: 1),
        backgroundColor: error ? AppColors.danger : null,
      ),
    );
  }

  Future<void> _save() async {
    if (_productId == null || !_complete) return;
    setState(() => _busy = true);
    final repo = ref.read(serialsRepositoryProvider);
    final branchId = ref.read(authControllerProvider).user?.branchId;
    final res = await repo.importSerials(
      productId: _productId!,
      serials: _serials,
      branchId: branchId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    res.when(
      success: (r) {
        ref.invalidate(serialsListProvider);
        ref.invalidate(serialStatusCountsProvider);
        Navigator.of(context).pop();
        _msg('تم حفظ ${r.$1} سيريال' + (r.$2 > 0 ? ' • تخطّي ${r.$2}' : ''));
      },
      failure: (f) => _msg(f.message, error: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(serialsProductsProvider);
    return AlertDialog(
      title: const Text('مسح سيريالات المورد'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            products.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('$e'),
              data: (list) => DropdownButtonFormField<int>(
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'المنتج',
                  isDense: true,
                ),
                items: list
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.name} (${p.code})'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() {
                  _productId = v;
                  _productName = list.firstWhere((e) => e.id == v).name;
                }),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'الكمية المطلوبة',
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _scan,
              focusNode: _scanFocus,
              autofocus: true,
              enabled: _productId != null && _required > 0,
              decoration: InputDecoration(
                labelText: 'امسح باركود المورد ثم Enter',
                prefixIcon: const Icon(Icons.qr_code_scanner),
                isDense: true,
                helperText: 'التركيز يعود تلقائياً بعد كل مسح',
              ),
              onSubmitted: (_) => _onScan(),
            ),
            const SizedBox(height: 12),
            // عدّاد الممسوح / المطلوب
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'تم مسح: ${_serials.length} / $_required',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _complete ? AppColors.success : AppColors.primary,
                  ),
                ),
                if (_serials.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(_serials.clear),
                    icon: const Icon(Icons.clear, size: 16),
                    label: const Text('مسح الكل'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 160,
              child: _serials.isEmpty
                  ? const Center(
                      child: Text(
                        'لا توجد سيريالات ممسوحة بعد',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _serials.length,
                      itemBuilder: (context, i) {
                        final idx = _serials.length - 1 - i; // الأحدث أعلى
                        return ListTile(
                          dense: true,
                          leading: Text('${idx + 1}'),
                          title: Text(_serials[idx]),
                          trailing: IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () =>
                                setState(() => _serials.removeAt(idx)),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: (_busy || !_complete || _productId == null) ? null : _save,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  _complete
                      ? 'حفظ (${_serials.length})'
                      : 'أكمل المسح (${_required - _serials.length} متبقي)',
                ),
        ),
      ],
    );
  }
}

/// حوار استيراد سيريالات من قائمة ملصقة.
class ImportSerialsDialog extends ConsumerStatefulWidget {
  const ImportSerialsDialog({super.key});
  @override
  ConsumerState<ImportSerialsDialog> createState() =>
      _ImportSerialsDialogState();
}

class _ImportSerialsDialogState extends ConsumerState<ImportSerialsDialog> {
  int? _productId;
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    if (_productId == null) return;
    final serials = _text.text
        .split(RegExp(r'[\n,;\t]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (serials.isEmpty) return;
    setState(() => _busy = true);
    final repo = ref.read(serialsRepositoryProvider);
    final branchId = ref.read(authControllerProvider).user?.branchId;
    final res = await repo.importSerials(
      productId: _productId!,
      serials: serials,
      branchId: branchId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    res.when(
      success: (r) {
        ref.invalidate(serialsListProvider);
        ref.invalidate(serialStatusCountsProvider);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم استيراد ${r.$1} • تم تخطّي ${r.$2} مكرر')),
        );
      },
      failure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(serialsProductsProvider);
    return AlertDialog(
      title: const Text('استيراد سيريالات'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            products.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('$e'),
              data: (list) => DropdownButtonFormField<int>(
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'المنتج',
                  isDense: true,
                ),
                items: list
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.name} (${p.code})'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _productId = v),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'الصق السيريالات (كل سيريال في سطر)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: (_busy || _productId == null) ? null : _import,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('استيراد'),
        ),
      ],
    );
  }
}

/// حوار تعديل بادئة سيريالات المنتج.
class UpdatePrefixDialog extends ConsumerStatefulWidget {
  const UpdatePrefixDialog({super.key});

  @override
  ConsumerState<UpdatePrefixDialog> createState() =>
      _UpdatePrefixDialogState();
}

class _UpdatePrefixDialogState extends ConsumerState<UpdatePrefixDialog> {
  int? _productId;
  final _oldPrefix = TextEditingController();
  final _newPrefix = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _oldPrefix.dispose();
    _newPrefix.dispose();
    super.dispose();
  }

  Future<void> _update() async {
    if (_productId == null || _newPrefix.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final db = sl<AppDatabase>();
    final count = await db.serialsDao.updatePrefix(
      productId: _productId!,
      newPrefix: _newPrefix.text.trim(),
      oldPrefix: _oldPrefix.text.trim().isEmpty ? null : _oldPrefix.text.trim(),
    );

    if (!mounted) return;
    setState(() => _busy = false);
    ref.invalidate(serialsListProvider);
    ref.invalidate(serialStatusCountsProvider);
    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم تحديث بادئة $count سيريال بنجاح!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(serialsProductsProvider);
    return AlertDialog(
      title: const Text('تعديل بادئة سيريالات المنتج'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'سيتم تغيير بادئة جميع سيريالات هذا المنتج دفعة واحدة إلى البادئة الجديدة.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            products.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('$e'),
              data: (list) => DropdownButtonFormField<int>(
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'المنتج *',
                  isDense: true,
                ),
                items: list
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.name} (${p.code})'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _productId = v),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _oldPrefix,
              decoration: const InputDecoration(
                labelText: 'البادئة القديمة (إختياري عند تحديد منتج)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newPrefix,
              decoration: const InputDecoration(
                labelText: 'البادئة الجديدة الصحيحة *',
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: (_busy ||
                  _productId == null ||
                  _newPrefix.text.trim().isEmpty)
              ? null
              : _update,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('تغيير البادئة'),
        ),
      ],
    );
  }
}

