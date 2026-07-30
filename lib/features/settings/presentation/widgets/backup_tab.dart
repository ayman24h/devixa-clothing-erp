import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/backup_service.dart';
import '../../../../core/utils/formatters.dart';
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
        _snack('تمت الاستعادة بنجاح — أعد تشغيل التطبيق لتطبيق التغييرات', null);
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
            title: 'النسخ الاحتياطي',
            subtitle: 'أنشئ نسخة احتياطية أو استعد قاعدة البيانات',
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
          const SizedBox(height: 16),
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
        ],
      ),
    );
  }
}
