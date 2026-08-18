import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/validators/validators.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../domain/entities/customer.dart';
import '../providers/customers_providers.dart';

/// شاشة إضافة / تعديل عميل.
class CustomerFormPage extends ConsumerStatefulWidget {
  const CustomerFormPage({super.key, this.customerId});
  final int? customerId;

  bool get isEdit => customerId != null;

  @override
  ConsumerState<CustomerFormPage> createState() => _CustomerFormPageState();
}

class _CustomerFormPageState extends ConsumerState<CustomerFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _c = <String, TextEditingController>{};
  String _status = 'active';
  String _code = '...';
  bool _loading = true;
  bool _saving = false;

  void _popOrGo() {
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(AppRoutes.dashboard);
    }
  }

  String _f(String k) => _c[k]?.text.trim() ?? '';

  @override
  void initState() {
    super.initState();
    for (final k in [
      'fullName',
      'phone',
      'altPhone',
      'nationalId',
      'address',
      'city',
      'governorate',
      'occupation',
      'employer',
      'monthlyIncome',
      'guarantorName',
      'guarantorPhone',
      'notes',
    ]) {
      _c[k] = TextEditingController();
    }
    _load();
  }

  Future<void> _load() async {
    final repo = ref.read(customersRepositoryProvider);
    if (widget.isEdit) {
      final res = await repo.getCustomer(widget.customerId!);
      res.when(
        success: (cust) {
          _code = cust.code;
          _status = cust.status;
          _c['fullName']!.text = cust.fullName;
          _c['phone']!.text = cust.phone;
          _c['altPhone']!.text = cust.altPhone ?? '';
          _c['nationalId']!.text = cust.nationalId ?? '';
          _c['address']!.text = cust.address ?? '';
          _c['city']!.text = cust.city ?? '';
          _c['governorate']!.text = cust.governorate ?? '';
          _c['occupation']!.text = cust.occupation ?? '';
          _c['employer']!.text = cust.employer ?? '';
          _c['monthlyIncome']!.text =
              cust.monthlyIncome?.toStringAsFixed(0) ?? '';
          _c['guarantorName']!.text = cust.guarantorName ?? '';
          _c['guarantorPhone']!.text = cust.guarantorPhone ?? '';
          _c['notes']!.text = cust.notes ?? '';
        },
        failure: (_) {},
      );
    } else {
      _code = await repo.nextCode();
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    for (final ctrl in _c.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final repo = ref.read(customersRepositoryProvider);
    final branchId = ref.read(authControllerProvider).user?.branchId;
    final income = double.tryParse(_f('monthlyIncome'));

    final draft = Customer(
      id: widget.customerId,
      code: _code,
      fullName: _f('fullName'),
      phone: _f('phone'),
      altPhone: _f('altPhone').isEmpty ? null : _f('altPhone'),
      nationalId: _f('nationalId').isEmpty ? null : _f('nationalId'),
      address: _f('address').isEmpty ? null : _f('address'),
      city: _f('city').isEmpty ? null : _f('city'),
      governorate: _f('governorate').isEmpty ? null : _f('governorate'),
      occupation: _f('occupation').isEmpty ? null : _f('occupation'),
      employer: _f('employer').isEmpty ? null : _f('employer'),
      monthlyIncome: income,
      guarantorName: _f('guarantorName').isEmpty ? null : _f('guarantorName'),
      guarantorPhone: _f('guarantorPhone').isEmpty
          ? null
          : _f('guarantorPhone'),
      notes: _f('notes').isEmpty ? null : _f('notes'),
      status: _status,
      branchId: branchId,
    );

    final Result result = widget.isEdit
        ? await repo.updateCustomer(draft)
        : await repo.addCustomer(draft);

    if (!mounted) return;
    setState(() => _saving = false);

    result.when(
      success: (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isEdit ? 'تم تعديل العميل' : 'تم إضافة العميل بنجاح',
            ),
          ),
        );
        _popOrGo();
      },
      failure: (f) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'تعديل عميل' : 'عميل جديد'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _popOrGo,
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.badge_outlined,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'كود العميل: $_code',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                _grid([
                                  _field(
                                    'fullName',
                                    'الاسم الكامل *',
                                    validator: (v) =>
                                        Validators.required(v, field: 'الاسم'),
                                  ),
                                  _field(
                                    'phone',
                                    'رقم الهاتف *',
                                    validator: Validators.egyptPhone,
                                  ),
                                  _field('altPhone', 'هاتف بديل'),
                                  _field(
                                    'nationalId',
                                    'الرقم القومي',
                                    validator: Validators.nationalId,
                                  ),
                                  _field('occupation', 'الوظيفة'),
                                  _field('employer', 'جهة العمل'),
                                  _field(
                                    'monthlyIncome',
                                    'الدخل الشهري',
                                    keyboard: TextInputType.number,
                                  ),
                                  _statusDropdown(),
                                ]),
                                const SizedBox(height: 8),
                                _field('address', 'العنوان'),
                                _grid([
                                  _field('city', 'المدينة'),
                                  _field('governorate', 'المحافظة'),
                                ]),
                                const Divider(height: 24),
                                const Text(
                                  'بيانات الضامن (اختياري)',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                _grid([
                                  _field('guarantorName', 'اسم الضامن'),
                                  _field('guarantorPhone', 'هاتف الضامن'),
                                ]),
                                const SizedBox(height: 8),
                                _field('notes', 'ملاحظات', maxLines: 2),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: _saving ? null : _popOrGo,
                              child: const Text('إلغاء'),
                            ),
                            const SizedBox(width: 12),
                            FilledButton.icon(
                              onPressed: _saving ? null : _save,
                              icon: _saving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save),
                              label: const Text('حفظ'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _grid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        if (isMobile) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children
                .map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: w,
                  ),
                )
                .toList(),
          );
        }
        final fieldWidth = (constraints.maxWidth - 16) / 2;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            children: children
                .map((w) => SizedBox(width: fieldWidth > 260 ? fieldWidth : 280, child: w))
                .toList(),
          ),
        );
      },
    );
  }

  Widget _field(
    String key,
    String label, {
    String? Function(String?)? validator,
    TextInputType? keyboard,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: _c[key],
      keyboardType: keyboard,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, isDense: true),
      validator: validator,
    );
  }

  Widget _statusDropdown() {
    return DropdownButtonFormField<String>(
      value: _status,
      decoration: const InputDecoration(labelText: 'الحالة', isDense: true),
      items: const [
        DropdownMenuItem(value: 'active', child: Text('نشط')),
        DropdownMenuItem(value: 'inactive', child: Text('غير نشط')),
        DropdownMenuItem(value: 'blacklisted', child: Text('قائمة سوداء')),
      ],
      onChanged: (v) => setState(() => _status = v ?? 'active'),
    );
  }
}
