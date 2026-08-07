import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../providers/serials_providers.dart';
import 'barcode_printer_helper.dart';

/// Dialog widget for bulk generating product serial numbers.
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
      final settings = await ref.read(appSettingsProvider.future);
      if (mounted) {
        await printBarcodesFor(
          _generated.map((s) => (serial: s, product: _productName)).toList(),
          context,
          settings,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Print failed: $e'),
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
