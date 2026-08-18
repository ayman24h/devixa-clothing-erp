import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../providers/vaults_providers.dart';

class AddVaultDialog extends ConsumerStatefulWidget {
  const AddVaultDialog({super.key});

  @override
  ConsumerState<AddVaultDialog> createState() => _AddVaultDialogState();
}

class _AddVaultDialogState extends ConsumerState<AddVaultDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');
  String _selectedType = 'cash_drawer';
  bool _isDefault = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _accountNumberController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final initialBalance = double.tryParse(_balanceController.text.trim()) ?? 0;
    final success = await ref.read(vaultsControllerProvider.notifier).addVault(
      name: _nameController.text.trim(),
      type: _selectedType,
      accountNumber: _accountNumberController.text.trim().isEmpty ? null : _accountNumberController.text.trim(),
      initialBalance: initialBalance,
      isDefault: _isDefault,
    );

    setState(() => _isLoading = false);
    if (mounted && success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمت إضافة الخزينة/الحساب بنجاح'), backgroundColor: AppColors.success),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    child: const Icon(Icons.account_balance, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('إضافة خزينة / حساب بنكي جديد',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('تعريف خزن كاشير، خزينة عامة، حساب بنكي أو محفظة إلكترونية',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 28),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم الخزينة / الحساب',
                  hintText: 'مثال: الخزينة الرئيسية، حساب بنك مصر، فودافون كاش...',
                  prefixIcon: Icon(Icons.label_outline),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'يرجى إدخال اسم الخزينة' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'نوع الحساب / الخزينة',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'cash_drawer', child: Text('درج كاشير نقدي')),
                  DropdownMenuItem(value: 'main_safe', child: Text('خزينة عامة رئيسية')),
                  DropdownMenuItem(value: 'bank', child: Text('حساب بنكي')),
                  DropdownMenuItem(value: 'e_wallet', child: Text('محفظة إلكترونية (فودافون كاش / انستاباي)')),
                ],
                onChanged: (val) => setState(() => _selectedType = val ?? 'cash_drawer'),
              ),
              const SizedBox(height: 16),
              if (_selectedType == 'bank' || _selectedType == 'e_wallet') ...[
                TextFormField(
                  controller: _accountNumberController,
                  decoration: InputDecoration(
                    labelText: _selectedType == 'bank' ? 'رقم الحساب البنكي / IBAN' : 'رقم الهاتف / المحفظة',
                    prefixIcon: const Icon(Icons.credit_card),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _balanceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'الرصيد الافتتاحي',
                  prefixIcon: Icon(Icons.attach_money),
                  suffixText: 'ج.م',
                ),
                validator: (val) {
                  if (val != null && val.trim().isNotEmpty && double.tryParse(val.trim()) == null) {
                    return 'قيمة غير صالحة';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تعيين كخزينة افتراضية للكاشير'),
                value: _isDefault,
                onChanged: (val) => setState(() => _isDefault = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 20),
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
                        : const Icon(Icons.add),
                    label: const Text('حفظ الخزينة'),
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
