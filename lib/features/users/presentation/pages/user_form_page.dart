import 'package:devixa_erp_system/shared/widgets/app_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/validators/validators.dart';
import '../providers/users_providers.dart';

class UserFormPage extends ConsumerStatefulWidget {
  const UserFormPage({super.key, this.userId});
  final int? userId;
  bool get isEdit => userId != null;
  @override
  ConsumerState<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends ConsumerState<UserFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  int? _roleId;
  bool _loading = true;
  bool _saving = false;

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _password.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.isEdit) {
      final users = await ref.read(usersListProvider.future);
      final user = users.where((u) => u.id == widget.userId).firstOrNull;
      if (user != null) {
        _fullName.text = user.fullName;
        _username.text = user.username;
        _phone.text = user.phone ?? '';
        _email.text = user.email ?? '';
        _roleId = user.roleId;
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_roleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى اختيار دور'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(usersRepositoryProvider);
    final res = widget.isEdit
        ? await repo.updateUser(
            id: widget.userId!,
            fullName: _fullName.text,
            phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            email: _email.text.trim().isEmpty ? null : _email.text.trim(),
            roleId: _roleId!,
            password: _password.text.isEmpty ? null : _password.text,
          )
        : await repo.createUser(
            username: _username.text.trim(),
            password: _password.text,
            fullName: _fullName.text.trim(),
            phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            email: _email.text.trim().isEmpty ? null : _email.text.trim(),
            roleId: _roleId!,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    res.when(
      success: (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isEdit ? 'تم تعديل المستخدم' : 'تم إنشاء المستخدم',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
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
    final asyncRoles = ref.watch(rolesListProvider);
    if (_loading)
      return AppScaffold(
        selectedIndex: 13,
        title: widget.isEdit ? 'تعديل مستخدم' : 'مستخدم جديد',
        body: const Center(child: CircularProgressIndicator()),
      );
    return AppScaffold(
      selectedIndex: 13,
      title: widget.isEdit ? 'تعديل مستخدم' : 'مستخدم جديد',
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
                      controller: _fullName,
                      decoration: const InputDecoration(
                        labelText: 'الاسم الكامل *',
                        isDense: true,
                      ),
                      validator: (v) =>
                          Validators.required(v, field: 'الاسم الكامل'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _username,
                      readOnly: widget.isEdit,
                      decoration: InputDecoration(
                        labelText: 'اسم المستخدم *',
                        isDense: true,
                        fillColor: widget.isEdit
                            ? (Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFF252538)
                                : const Color(0xFFF5F6FA))
                            : null,
                      ),
                      validator: (v) {
                        if (widget.isEdit) return null;
                        if (v == null || v.trim().isEmpty)
                          return 'اسم المستخدم مطلوب';
                        if (v.trim().length < 3)
                          return 'يجب أن يكون 3 أحرف على الأقل';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: widget.isEdit
                            ? 'كلمة المرور (اتركها فارغة للإبقاء)'
                            : 'كلمة المرور *',
                        isDense: true,
                      ),
                      validator: (v) {
                        if (widget.isEdit) return null;
                        if (v == null || v.isEmpty) return 'كلمة المرور مطلوبة';
                        if (v.length < 4) return 'يجب أن تكون 4 أحرف على الأقل';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'الهاتف',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'البريد الإلكتروني',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    asyncRoles.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (e, _) => Text('خطأ: $e'),
                      data: (roles) => DropdownButtonFormField<int>(
                        value: _roleId,
                        decoration: const InputDecoration(
                          labelText: 'الدور *',
                          isDense: true,
                        ),
                        items: roles
                            .map(
                              (r) => DropdownMenuItem<int>(
                                value: r.id,
                                child: Text(r.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _roleId = v),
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
