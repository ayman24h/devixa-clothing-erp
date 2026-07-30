import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/helpers/password_hasher.dart';
import '../../../../core/services/backup_service.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../database/app_database.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../domain/entities/settings_entities.dart';
import '../providers/settings_providers.dart';
import 'settings_common.dart';

/// النسخ الاحتياطي: مسار الحفظ، إنشاء نسخة، استعادة من سجل أو من ملف.
class BackupTab extends ConsumerStatefulWidget {
  const BackupTab({super.key});
  @override
  ConsumerState<BackupTab> createState() => _BackupTabState();
}

class _BackupTabState extends ConsumerState<BackupTab> {
  final TextEditingController _backupPathController = TextEditingController();
  bool _creating = false;
  bool _savingPath = false;
  bool _restoringFile = false;

  @override
  void initState() {
    super.initState();
    _loadBackupPath();
  }

  @override
  void dispose() {
    _backupPathController.dispose();
    super.dispose();
  }

  Future<void> _loadBackupPath() async {
    final repo = ref.read(settingsRepositoryProvider);
    final result = await repo.getSettings();
    result.when(
      success: (s) {
        if (s == null) return;
        _backupPathController.text = s.backupPath ?? '';
      },
      failure: (_) {},
    );
  }

  Future<void> _saveBackupPath() async {
    setState(() => _savingPath = true);
    try {
      final repo = ref.read(settingsRepositoryProvider);
      final current = await repo.getSettings();
      await current.when(
        success: (s) async {
          final base = s ?? const AppSettingsEntity();
          final res = await repo.updateSettings(
            base.copyWith(
              backupPath: _backupPathController.text.trim().isEmpty
                  ? null
                  : _backupPathController.text.trim(),
            ),
          );
          if (!mounted) return;
          res.when(
            success: (_) => _snack('تم حفظ مسار النسخ الاحتياطي', null),
            failure: (f) => _snack(f.message, AppColors.danger),
          );
        },
        failure: (f) {
          if (!mounted) return;
          _snack(f.message, AppColors.danger);
        },
      );
    } finally {
      if (mounted) setState(() => _savingPath = false);
    }
  }

  Future<void> _createBackup() async {
    setState(() => _creating = true);
    try {
      final backupService = sl<BackupService>();
      final repo = ref.read(settingsRepositoryProvider);
      final settings = await repo.getSettings();
      final backupBasePath =
          settings.when(success: (s) => s?.backupPath, failure: (_) => null);
      final now = DateTime.now();
      final backupName =
          'backup_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour}${now.minute}.sqlite';
      final file = await backupService.createBackup(
        backupName,
        backupBasePath: backupBasePath,
      );
      await repo.addBackup(
        BackupEntity(
          name: backupName,
          path: file.path,
          size: await file.length(),
          status: 'completed',
        ),
      );
      if (mounted) {
        ref.invalidate(backupsProvider);
        _snack('تم إنشاء النسخة: $backupName', null);
      }
    } catch (e) {
      if (mounted) _snack('فشل النسخ الاحتياطي: $e', AppColors.danger);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _restoreBackup(String backupPath) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الاستعادة'),
        content: const Text(
          'هل أنت متأكد من استعادة هذه النسخة؟ سيؤدي ذلك إلى استبدال قاعدة البيانات الحالية.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final backupService = sl<BackupService>();
      await backupService.restoreBackup(backupPath);
      if (mounted) {
        _snack('تمت استعادة البيانات بنجاح، جاري الانتقال لتسجيل الدخول...', AppColors.success);
        ref.read(authControllerProvider.notifier).logout();
        context.go(AppRoutes.login);
      }
    } catch (e) {
      if (mounted) _snack('فشل الاستعادة: $e', AppColors.danger);
    }
  }

  Future<void> _restoreFromDeviceFile() async {
    setState(() => _restoringFile = true);
    try {
      final XFile? pickedFile = await openFile(
        acceptedTypeGroups: <XTypeGroup>[
          const XTypeGroup(
            label: 'ملفات النسخ الاحتياطي',
            extensions: <String>['sqlite', 'db', 'db3'],
          ),
        ],
      );
      if (pickedFile == null) return;
      await _restoreBackup(pickedFile.path);
    } catch (e) {
      if (mounted) _snack('فشل اختيار الملف: $e', AppColors.danger);
    } finally {
      if (mounted) setState(() => _restoringFile = false);
    }
  }

  void _snack(String msg, Color? color) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: color),
      );

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(backupsProvider);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SettingsSectionHeader(
            title: 'النسخ الاحتياطي وإعادة الضبط',
            subtitle: 'أنشئ نسخة احتياطية، استعد البيانات، أو أعد ضبط المصنع',
            icon: Icons.backup_outlined,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _backupPathController,
            decoration: const InputDecoration(
              labelText: 'مسار مجلد النسخ الاحتياطي',
              hintText: 'اتركه فارغًا لاستخدام المسار الافتراضي',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _savingPath ? null : _saveBackupPath,
              icon: _savingPath
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('حفظ المسار'),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'السجلات المتاحة',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _restoringFile ? null : _restoreFromDeviceFile,
                    icon: _restoringFile
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.upload_file),
                    label: const Text('استعادة من ملف'),
                  ),
                  FilledButton.icon(
                    onPressed: _creating ? null : _createBackup,
                    icon: _creating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.backup),
                    label: const Text('نسخة احتياطية'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
              data: (list) => list.isEmpty
                  ? const SettingsEmpty(
                      message: 'لا توجد نسخ احتياطية',
                      icon: Icons.backup_outlined,
                    )
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final b = list[i];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.backup_outlined,
                                color: AppColors.primary),
                            title: Text(b.name),
                            subtitle: Text(
                              '${Formatters.dateTime(b.createdAt ?? DateTime.now())} • ${(b.size / 1024).toStringAsFixed(0)} KB\n${b.path}',
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.restore_outlined,
                                      color: AppColors.success),
                                  tooltip: 'استعادة',
                                  onPressed: () => _restoreBackup(b.path),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppColors.danger),
                                  tooltip: 'حذف',
                                  onPressed: () async {
                                    await ref
                                        .read(settingsRepositoryProvider)
                                        .deleteBackup(b.id!);
                                    ref.invalidate(backupsProvider);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 12),
          // Factory Reset Card Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.danger,
                  size: 32,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إعادة ضبط المصنع بالكامل (Factory Reset)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.danger,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'تصفير وحذف كافة بيانات التطبيق نهائياً وإعادة النظام لربط الإعداد الأولي.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final resetDone = await showDialog<bool>(
                      context: context,
                      builder: (_) => const _ResetSystemDataDialog(),
                    );
                    if (resetDone == true && context.mounted) {
                      _snack('تمت إعادة ضبط المصنع وتصفير البيانات بنجاح', AppColors.success);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                  ),
                  icon: const Icon(Icons.restore_from_trash_rounded, size: 18),
                  label: const Text('إعادة ضبط المصنع'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetSystemDataDialog extends ConsumerStatefulWidget {
  const _ResetSystemDataDialog();

  @override
  ConsumerState<_ResetSystemDataDialog> createState() =>
      __ResetSystemDataDialogState();
}

class __ResetSystemDataDialogState
    extends ConsumerState<_ResetSystemDataDialog> {
  late final String _verificationCode;
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _verificationCode = _generate15DigitCode();
  }

  String _generate15DigitCode() {
    final random = Random();
    final buffer = StringBuffer();
    for (var i = 0; i < 15; i++) {
      buffer.write(random.nextInt(10));
    }
    return buffer.toString();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _performReset() async {
    final enteredCode = _codeController.text.trim();
    final enteredPassword = _passwordController.text;

    if (enteredCode != _verificationCode) {
      setState(() => _error = 'رمز التأكيد المكون من 15 رقم غير مطابق!');
      return;
    }

    if (enteredPassword.isEmpty) {
      setState(() => _error = 'يرجى إدخال كلمة المرور لتأكيد العملية!');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final db = sl<AppDatabase>();
      final authState = ref.read(authControllerProvider);
      final username = authState.user?.username ?? 'admin';
      final dbUser = await db.usersDao.findByUsername(username);

      if (dbUser == null ||
          !PasswordHasher.verify(enteredPassword, dbUser.passwordHash)) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _error = 'كلمة المرور غير صحيحة!';
          });
        }
        return;
      }

      // Execute full system reset
      await db.resetAllData();

      if (mounted) {
        ref.read(authControllerProvider.notifier).logout();
        ref.invalidate(isSetupRequiredProvider);
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'حدث خطأ أثناء ضبط المصنع: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 30),
          SizedBox(width: 10),
          Text(
            'تأكيد إعادة ضبط المصنع الشامل',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.danger,
              fontSize: 18,
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Warning Box
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: const Text(
                '⚠️ تحذير شديد الخطورة: هذه العملية ستؤدي إلى مسح كلي لكافة بيانات النظام (المنتجات، الفواتير، التقسيط، السيريالات، والعملاء) وإعادة النظام إلى شاشة الإعداد الأولي. لا يمكن التراجع بعد الضغط على تأكيد!',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: AppColors.danger,
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Random 15-Digit Verification Box
            const Text(
              '1. اكتب رمز التأكيد العشوائي التالي (15 رقم):',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0F172A)
                    : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.4),
                ),
              ),
              child: Center(
                child: Text(
                  _verificationCode,
                  style: const TextStyle(
                    color: AppColors.neonAccent,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3.0,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'رمز التأكيد (15 رقم)',
                hintText: 'اكتب الرمز هنا...',
                prefixIcon: const Icon(
                  Icons.pin_outlined,
                  color: AppColors.primary,
                ),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Password Field
            const Text(
              '2. أدخل كلمة المرور لتأكيد صلاحية الحذف:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              onSubmitted: (_) => _performReset(),
              decoration: InputDecoration(
                labelText: 'كلمة المرور الخاصة بك',
                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: AppColors.primary,
                ),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
          child: const Text('إلغاء'),
        ),
        FilledButton.icon(
          onPressed: _isLoading ? null : _performReset,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          icon: _isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.delete_forever_rounded, size: 20),
          label: const Text(
            'تأكيد مسح البيانات بالكامل',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
