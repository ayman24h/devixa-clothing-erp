import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../providers/serials_providers.dart';

/// Dialog widget for importing a bulk list of serial numbers pasted from clipboard/text.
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
