import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/app_scaffold.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/validators/validators.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../domain/entities/expense.dart';
import '../providers/expenses_providers.dart';

class ExpenseFormPage extends ConsumerStatefulWidget {
  const ExpenseFormPage({super.key, this.expenseId});
  final int? expenseId;

  bool get isEdit => expenseId != null;

  @override
  ConsumerState<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends ConsumerState<ExpenseFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  int? _categoryId;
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
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = ref.read(expensesRepositoryProvider);
    if (widget.isEdit) {
      final res = await repo.getExpense(widget.expenseId!);
      res.when(
        success: (e) {
          _code = e.code;
          _categoryId = e.categoryId;
          _amount.text = e.amount.toStringAsFixed(2);
          _notes.text = e.notes ?? '';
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
    final repo = ref.read(expensesRepositoryProvider);
    final user = ref.read(authControllerProvider).user;
    final draft = Expense(
      id: widget.expenseId,
      code: _code,
      categoryId: _categoryId,
      amount: double.tryParse(_amount.text) ?? 0,
      employeeId: user?.id,
      branchId: user?.branchId,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
    final res = widget.isEdit
        ? await repo.updateExpense(draft)
        : await repo.addExpense(draft);
    if (mounted) {
      setState(() => _saving = false);
      res.when(
        success: (_) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.isEdit ? 'تم تعديل المصروف' : 'تم إضافة المصروف',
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
    final asyncCategories = ref.watch(expenseCategoriesProvider);

    if (_loading) {
      return AppScaffold(
        selectedIndex: 10,
        title: widget.isEdit ? 'تعديل مصروف' : 'مصروف جديد',
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return AppScaffold(
      selectedIndex: 10,
      title: widget.isEdit ? 'تعديل مصروف' : 'مصروف جديد',
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      initialValue: _code,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'رقم المصروف',
                        isDense: true,
                        fillColor: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF252538)
                            : const Color(0xFFF5F6FA),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Category dropdown
                    asyncCategories.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (e, _) => Text('خطأ تحميل التصنيفات: $e'),
                      data: (cats) => DropdownButtonFormField<int?>(
                        value: _categoryId,
                        decoration: const InputDecoration(
                          labelText: 'التصنيف',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('غير مصنف'),
                          ),
                          ...cats.map(
                            (c) => DropdownMenuItem<int?>(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          ),
                        ],
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _amount,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'المبلغ *',
                        isDense: true,
                      ),
                      validator: (v) =>
                          Validators.positiveNumber(v, field: 'المبلغ'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notes,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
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
      ),
    );
  }
}
