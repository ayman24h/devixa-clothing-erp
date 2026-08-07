import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../providers/serials_providers.dart';

/// Dialog widget for sequential barcode scanning of supplier serials.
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
    _scanFocus.requestFocus(); // Re-focus for sequential barcode scanning
    if (code.isEmpty) return;
    if (_required > 0 && _serials.length >= _required) {
      _msg('تم مسح العدد المطلوب بالكامل', error: true);
      return;
    }
    // Prevent duplicate scanning in current session
    if (_serials.contains(code)) {
      _msg('السيريال «$code» ممسوح بالفعل', error: true);
      return;
    }
    // Prevent duplicate scanning against database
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
              decoration: const InputDecoration(
                labelText: 'امسح باركود المورد ثم Enter',
                prefixIcon: Icon(Icons.qr_code_scanner),
                isDense: true,
                helperText: 'التركيز يعود تلقائياً بعد كل مسح',
              ),
              onSubmitted: (_) => _onScan(),
            ),
            const SizedBox(height: 12),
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
                        final idx = _serials.length - 1 - i;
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
