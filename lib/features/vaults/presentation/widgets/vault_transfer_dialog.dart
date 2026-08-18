import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../providers/vaults_providers.dart';

class VaultTransferDialog extends ConsumerStatefulWidget {
  final int? initialFromVaultId;

  const VaultTransferDialog({super.key, this.initialFromVaultId});

  @override
  ConsumerState<VaultTransferDialog> createState() => _VaultTransferDialogState();
}

class _VaultTransferDialogState extends ConsumerState<VaultTransferDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  int? _fromVaultId;
  int? _toVaultId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fromVaultId = widget.initialFromVaultId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fromVaultId == _toVaultId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يمكن التحويل لنفس الخزينة'), backgroundColor: AppColors.danger),
      );
      return;
    }

    setState(() => _isLoading = true);
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    final success = await ref.read(vaultsControllerProvider.notifier).createTransfer(
      fromVaultId: _fromVaultId!,
      toVaultId: _toVaultId!,
      amount: amount,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    setState(() => _isLoading = false);
    if (mounted && success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم التحويل النقدي بنجاح'), backgroundColor: AppColors.success),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncVaults = ref.watch(vaultsListProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 480,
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
                    child: const Icon(Icons.swap_horiz, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تحويل نقدي بين الخزائن والحسابات',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('ترحيل النقدية من درج الكاشير إلى الخزينة الرئيسية أو البنك',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 28),
              asyncVaults.when(
                data: (vaults) {
                  if (_fromVaultId == null && vaults.isNotEmpty) {
                    _fromVaultId = vaults.first.id;
                  }
                  if (_toVaultId == null && vaults.length > 1) {
                    _toVaultId = vaults[1].id;
                  }

                  return Column(
                    children: [
                      DropdownButtonFormField<int>(
                        value: _fromVaultId,
                        decoration: const InputDecoration(
                          labelText: 'التحويل من (الخزينة المصدر)',
                          prefixIcon: Icon(Icons.outbox),
                        ),
                        items: vaults.map((v) {
                          return DropdownMenuItem(
                            value: v.id,
                            child: Text('${v.name} (الرصيد: ${v.balance} ج.م)'),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _fromVaultId = val),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        value: _toVaultId,
                        decoration: const InputDecoration(
                          labelText: 'التحويل إلى (الخزينة المستلمة)',
                          prefixIcon: Icon(Icons.move_to_inbox),
                        ),
                        items: vaults.map((v) {
                          return DropdownMenuItem(
                            value: v.id,
                            child: Text('${v.name} (الرصيد: ${v.balance} ج.م)'),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _toVaultId = val),
                      ),
                    ],
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'المبلغ المراد تحويله',
                  prefixIcon: Icon(Icons.attach_money),
                  suffixText: 'ج.م',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'يرجى إدخال المبلغ';
                  final num = double.tryParse(val.trim());
                  if (num == null || num <= 0) return 'المبلغ يجب أن يكون أكبر من صفر';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'البيان / ملاحظات التحويل (اختياري)',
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
                        : const Icon(Icons.send),
                    label: const Text('تأكيد التحويل الآن'),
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
