import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../database/app_database.dart';
import '../providers/serials_providers.dart';

/// Dialog widget for batch updating serial number prefixes for a product.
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
