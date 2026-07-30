import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/app_scaffold.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/validators/validators.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../domain/entities/supplier.dart';
import '../providers/suppliers_providers.dart';

class SupplierFormPage extends ConsumerStatefulWidget {
  const SupplierFormPage({super.key, this.supplierId});
  final int? supplierId;

  bool get isEdit => supplierId != null;

  @override
  ConsumerState<SupplierFormPage> createState() => _SupplierFormPageState();
}

class _SupplierFormPageState extends ConsumerState<SupplierFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  String _status = 'active';
  String _code = '...';
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = ref.read(suppliersRepositoryProvider);
    if (widget.isEdit) {
      final res = await repo.getSupplier(widget.supplierId!);
      res.when(
        success: (s) {
          _code = s.code;
          _status = s.status;
          _name.text = s.name;
          _phone.text = s.phone ?? '';
          _address.text = s.address ?? '';
          _notes.text = s.notes ?? '';
        },
        failure: (_) {},
      );
    } else {
      _code = await repo.nextCode();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(suppliersRepositoryProvider);
    final user = ref.read(authControllerProvider).user;
    final draft = Supplier(
      id: widget.supplierId,
      code: _code,
      name: _name.text.trim(),
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      address: _address.text.trim().isEmpty ? null : _address.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      status: _status,
      branchId: user?.branchId,
    );
    final res = widget.isEdit
        ? await repo.updateSupplier(draft)
        : await repo.addSupplier(draft);
    if (mounted) {
      setState(() => _saving = false);
      res.when(
        success: (_) {
          ref.invalidate(suppliersListProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.isEdit ? 'تم تعديل المورد' : 'تم إضافة المورد',
              ),
              backgroundColor: AppColors.success,
            ),
          );
          context.pop();
        },
        failure: (f) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(f.message),
              backgroundColor: AppColors.danger,
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_loading) {
      return AppScaffold(
        selectedIndex: 8,
        title: widget.isEdit ? 'تعديل مورد' : 'مورد جديد',
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return AppScaffold(
      selectedIndex: 8,
      title: widget.isEdit ? 'تعديل مورد' : 'مورد جديد',
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: Card(
                  elevation: isDark ? 2 : 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.business_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.isEdit
                                      ? 'تعديل بيانات المورد'
                                      : 'بيانات المورد الجديد',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'أدخل المعلومات الأساسية للمورد لسرعة الوصول والتوريد',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: isDark
                                            ? Colors.white60
                                            : AppColors.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(height: 32),
                        _field('الكود', _code, readOnly: true, prefixIcon: Icons.qr_code_outlined),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _name,
                          decoration: const InputDecoration(
                            labelText: 'اسم المورد *',
                            isDense: true,
                            prefixIcon: Icon(Icons.business_center_outlined, size: 20),
                          ),
                          validator: (v) =>
                              Validators.required(v, field: 'اسم المورد'),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'الهاتف',
                            isDense: true,
                            prefixIcon: Icon(Icons.phone_outlined, size: 20),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _address,
                          decoration: const InputDecoration(
                            labelText: 'العنوان',
                            isDense: true,
                            prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _notes,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'ملاحظات',
                            isDense: true,
                            prefixIcon: Icon(Icons.note_alt_outlined, size: 20),
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _status,
                          decoration: const InputDecoration(
                            labelText: 'الحالة',
                            isDense: true,
                            prefixIcon: Icon(Icons.toggle_on_outlined, size: 20),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'active', child: Text('نشط')),
                            DropdownMenuItem(
                              value: 'archived',
                              child: Text('مؤرشف'),
                            ),
                          ],
                          onChanged: (v) => setState(() => _status = v ?? 'active'),
                        ),
                        const SizedBox(height: 28),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: _saving ? null : () => context.pop(),
                              child: const Text('إلغاء'),
                            ),
                            const SizedBox(width: 12),
                            FilledButton.icon(
                              onPressed: _saving ? null : _save,
                              icon: _saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_outlined),
                              label: const Text('حفظ البيانات'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(String label, String value, {bool readOnly = false, IconData? prefixIcon}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      initialValue: value,
      readOnly: readOnly,
      style: TextStyle(
        fontWeight: readOnly ? FontWeight.bold : FontWeight.normal,
        color: readOnly
            ? (isDark ? Colors.white : AppColors.textPrimary)
            : null,
      ),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: readOnly,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20) : null,
        fillColor: readOnly
            ? (isDark ? const Color(0xFF252538) : const Color(0xFFF5F6FA))
            : null,
      ),
    );
  }
}
