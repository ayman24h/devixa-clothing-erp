import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../providers/vaults_providers.dart';

class OpenShiftDialog extends ConsumerStatefulWidget {
  const OpenShiftDialog({super.key});

  @override
  ConsumerState<OpenShiftDialog> createState() => _OpenShiftDialogState();
}

class _OpenShiftDialogState extends ConsumerState<OpenShiftDialog> {
  final _formKey = GlobalKey<FormState>();
  final _startingCashController = TextEditingController(text: '0');
  final _notesController = TextEditingController();
  int? _selectedVaultId;
  bool _isLoading = false;

  @override
  void dispose() {
    _startingCashController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final startingCash = double.tryParse(_startingCashController.text.trim()) ?? 0;
    final success = await ref.read(vaultsControllerProvider.notifier).openShift(
      startingCash: startingCash,
      vaultId: _selectedVaultId,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    setState(() => _isLoading = false);
    if (mounted && success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم فتح الوردية بنجاح. بالتوفيق!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncVaults = ref.watch(vaultsListProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 460,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.access_time_filled, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('بدء وردية كاشير جديدة',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('أدخل العهدة الافتتاحية في درج الكاشير',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              asyncVaults.when(
                data: (vaults) {
                  if (_selectedVaultId == null && vaults.isNotEmpty) {
                    _selectedVaultId = vaults.firstWhere((v) => v.isDefault, orElse: () => vaults.first).id;
                  }
                  return DropdownButtonFormField<int>(
                    value: _selectedVaultId,
                    decoration: const InputDecoration(
                      labelText: 'اختر الخزينة / درج الكاشير',
                      prefixIcon: Icon(Icons.point_of_sale),
                    ),
                    items: vaults.map((v) {
                      return DropdownMenuItem(
                        value: v.id,
                        child: Text('${v.name} (الرصيد: ${v.balance} ج.م)'),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedVaultId = val),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _startingCashController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'العهدة الافتتاحية (النقدية بالدرج)',
                  prefixIcon: Icon(Icons.payments_outlined),
                  suffixText: 'ج.م',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'يرجى إدخال المبلغ الافتتاحي';
                  if (double.tryParse(val.trim()) == null) return 'قيمة غير صالحة';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات الوردية (اختياري)',
                  prefixIcon: Icon(Icons.note_alt_outlined),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                    child: const Text('إلغاء'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _isLoading ? null : _submit,
                    icon: _isLoading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.play_arrow),
                    label: const Text('بدء الوردية الآن'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
