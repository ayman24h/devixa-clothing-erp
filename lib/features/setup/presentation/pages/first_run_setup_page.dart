import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/helpers/password_hasher.dart';
import '../../../../core/services/backup_service.dart';
import '../../../../core/services/first_run_service.dart';
import '../../../../core/validators/validators.dart';
import '../../../../database/app_database.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';

/// First run setup screen modes.
enum _SetupMode { welcome, setup, restore }

/// First-run setup wizard page — presented on fresh installation.
/// Provides three operational modes: welcome splash, company & admin setup wizard, and database restore.
class FirstRunSetupPage extends ConsumerStatefulWidget {
  const FirstRunSetupPage({super.key});

  @override
  ConsumerState<FirstRunSetupPage> createState() => _FirstRunSetupPageState();
}

class _FirstRunSetupPageState extends ConsumerState<FirstRunSetupPage> {
  // Current screen mode (welcome / setup wizard / restore backup)
  _SetupMode _mode = _SetupMode.welcome;

  int _step = 0;
  bool _saving = false;
  String? _error;

  // Step 1: Company
  final _companyFormKey = GlobalKey<FormState>();
  final _companyName = TextEditingController();
  final _companyPhone = TextEditingController();
  final _companyAddress = TextEditingController();
  final _commercialRegister = TextEditingController();
  String _currency = 'EGP';

  // Step 2: Admin
  final _adminFormKey = GlobalKey<FormState>();
  final _adminFullName = TextEditingController();
  final _adminUsername = TextEditingController();
  final _adminPassword = TextEditingController();
  final _adminConfirmPassword = TextEditingController();

  // Restore Backup state
  String? _selectedBackupPath;
  String? _selectedBackupName;
  bool _isValidating = false;
  bool _isValidBackup = false;
  bool _isRestoring = false;
  String? _restoreError;

  @override
  void dispose() {
    _companyName.dispose();
    _companyPhone.dispose();
    _companyAddress.dispose();
    _commercialRegister.dispose();
    _adminFullName.dispose();
    _adminUsername.dispose();
    _adminPassword.dispose();
    _adminConfirmPassword.dispose();
    super.dispose();
  }

  // ──────────────────────────────────────────────────────────────
  //  Fresh Setup Completion Logic
  // ──────────────────────────────────────────────────────────────

  Future<void> _completeSetup() async {
    if (!_adminFormKey.currentState!.validate()) return;
    if (_adminPassword.text != _adminConfirmPassword.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final db = sl<AppDatabase>();

      // 1) Save company profile settings
      await db
          .into(db.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              companyName: Value(_companyName.text.trim()),
              phone: Value(
                _companyPhone.text.trim().isEmpty
                    ? null
                    : _companyPhone.text.trim(),
              ),
              address: Value(
                _companyAddress.text.trim().isEmpty
                    ? null
                    : _companyAddress.text.trim(),
              ),
              commercialRegister: Value(
                _commercialRegister.text.trim().isEmpty
                    ? null
                    : _commercialRegister.text.trim(),
              ),
              currency: Value(_currency),
              language: const Value(AppConstants.defaultLocale),
            ),
          );

      // 2) Create super admin user account
      final roles = await db.usersDao.allRoles();
      final adminRole = roles
          .where((r) => r.description == 'system_admin')
          .firstOrNull;
      if (adminRole == null) {
        throw Exception('System administrator role not found');
      }

      final branchId = await db
          .select(db.branches)
          .get()
          .then((branches) => branches.isEmpty ? null : branches.first.id);

      await db.usersDao.createUserWithRole(
        username: _adminUsername.text.trim(),
        passwordHash: PasswordHasher.hash(_adminPassword.text),
        fullName: _adminFullName.text.trim(),
        branchId: branchId,
        roleId: adminRole.id,
      );

      // 3) Mark first-run initialization as completed
      await FirstRunService.setFirstRunCompleted();

      if (mounted) {
        // Invalidate setup state and navigate to login screen
        ref.invalidate(isSetupRequiredProvider);
        context.go(AppRoutes.login);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Setup failed: $e';
        });
      }
    }
  }

  // ──────────────────────────────────────────────────────────────
  //  Database Restore Logic
  // ──────────────────────────────────────────────────────────────

  /// Validates selected database backup file by verifying tables and settings DAO query capability.
  Future<bool> _validateBackup(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return false;

      // Check file size minimum
      final size = await file.length();
      if (size < 100) return false;

      // Open file as test SQLite database connection and verify core schema tables
      final executor = NativeDatabase(file);
      final db = AppDatabase.forTesting(executor);
      try {
        final result = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('invoices', 'products', 'users')",
            )
            .get();
        if (result.isEmpty) return false;

        // Verify settings query execution
        await db.settingsDao.getSettings();
        return true;
      } finally {
        await db.close();
      }
    } catch (e) {
      return false;
    }
  }

  /// Opens file picker to select database backup file.
  Future<void> _pickBackupFile() async {
    setState(() {
      _isValidating = true;
      _restoreError = null;
      _isValidBackup = false;
      _selectedBackupPath = null;
      _selectedBackupName = null;
    });

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        // Selection cancelled by user
        if (mounted) {
          setState(() => _isValidating = false);
        }
        return;
      }

      final filePath = result.files.single.path;
      if (filePath == null) {
        if (mounted) {
          setState(() {
            _isValidating = false;
            _restoreError = 'Could not obtain file path';
          });
        }
        return;
      }

      final fileName = result.files.single.name;

      // Validate backup file integrity
      final isValid = await _validateBackup(filePath);

      if (mounted) {
        setState(() {
          _selectedBackupPath = filePath;
          _selectedBackupName = fileName;
          _isValidBackup = isValid;
          _isValidating = false;
          if (!isValid) {
            _restoreError = 'Selected file is not a valid ERP database backup';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isValidating = false;
          _restoreError = 'Error selecting file: $e';
        });
      }
    }
  }

  /// Performs database restoration procedure from selected backup file.
  Future<void> _performRestore() async {
    if (_selectedBackupPath == null || !_isValidBackup) return;

    setState(() {
      _isRestoring = true;
      _restoreError = null;
    });

    try {
      // Restore database from selected file
      final backupService = sl<BackupService>();
      await backupService.restoreBackup(_selectedBackupPath!);

      // Mark first-run initialization as completed
      await FirstRunService.setFirstRunCompleted();

      if (mounted) {
        setState(() => _isRestoring = false);

        // Display success confirmation dialog
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            icon: const Icon(
              Icons.check_circle,
              color: AppColors.success,
              size: 48,
            ),
            title: const Text('تمت الاستعادة بنجاح'),
            content: const Text(
              'تمت الاستعادة بنجاح. يرجى إعادة تشغيل التطبيق.',
              textAlign: TextAlign.center,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  ref.invalidate(isSetupRequiredProvider);
                  if (context.mounted) {
                    context.go(AppRoutes.login);
                  }
                },
                child: const Text('الانتقال لتسجيل الدخول'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRestoring = false;
          _restoreError = 'Restore failed: $e';
        });
      }
    }
  }


  // ──────────────────────────────────────────────────────────────
  //  واجهة المستخدم
  // ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF0F172A),
                    Color(0xFF1E293B),
                    Color(0xFF0F2027),
                  ]
                : const [
                    Color(0xFF0F2027),
                    Color(0xFF203A43),
                    Color(0xFF2C5364),
                  ],
          ),
        ),
        child: Stack(
          children: [
            // Ambient Decorative Glow Circles
            Positioned(
              top: -80,
              right: -80,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.18),
                ),
              ),
            ),
            Positioned(
              bottom: -100,
              left: -100,
              child: Container(
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: 0.15),
                ),
              ),
            ),
            // Setup Card
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Container(
                    padding: const EdgeInsets.all(36),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B).withValues(alpha: 0.95)
                          : Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : AppColors.primary.withValues(alpha: 0.15),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 30,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Logo + Glowing Ring
                        Center(
                          child: Container(
                            width: 80,
                            height: 80,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2563EB), Color(0xFF00E676)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.35),
                                  blurRadius: 18,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/app_icon.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  AppConstants.appName,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: isDark ? Colors.white : AppColors.textPrimary,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.neonAccent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'ERP',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'الإصدار ${AppConstants.appVersion}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? Colors.white60 : AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Main Step Content
                        if (_mode == _SetupMode.welcome) _welcomeScreen(),
                        if (_mode == _SetupMode.setup) ...[
                          _stepIndicator(),
                          const SizedBox(height: 24),
                          if (_step == 0) _companyStep(),
                          if (_step == 1) _adminStep(),
                          if (_error != null) _errorBanner(),
                        ],
                        if (_mode == _SetupMode.restore) _restoreBackupStep(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── شاشة الترحيب ───

  Widget _welcomeScreen() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'مرحبًا بك في النظام',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? Colors.white : AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'اختر طريقة البدء: تسجيل جديد أو استرجاع نسخة احتياطية',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? Colors.white70 : AppColors.textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 28),

        // زر تسجيل جديد
        _welcomeChoiceCard(
          icon: Icons.add_circle_outline,
          title: 'تسجيل جديد',
          subtitle: 'إعداد النظام لأول مرة ببيانات الشركة والمدير',
          color: AppColors.primary,
          onTap: () => setState(() {
            _mode = _SetupMode.setup;
            _step = 0;
            _error = null;
          }),
        ),
        const SizedBox(height: 16),

        // زر استرجاع Backup
        _welcomeChoiceCard(
          icon: Icons.restore,
          title: 'استرجاع Backup',
          subtitle: 'استرجاع بياناتك من نسخة احتياطية سابقة',
          color: AppColors.accent,
          onTap: () => setState(() {
            _mode = _SetupMode.restore;
            _restoreError = null;
          }),
        ),
      ],
    );
  }

  Widget _welcomeChoiceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: color.withValues(alpha: 0.06),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.04)
                : AppColors.background,
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: isDark ? Colors.white60 : AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_left,
                color: isDark ? Colors.white54 : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── مؤشر الخطوات ───

  Widget _stepIndicator() {
    return Row(
      children: [
        _stepCircle(0, 'الشركة'),
        const Expanded(child: Divider()),
        _stepCircle(1, 'المدير'),
      ],
    );
  }

  Widget _stepCircle(int step, String label) {
    final active = _step == step;
    final done = _step > step;
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: done
              ? AppColors.success
              : active
              ? AppColors.primary
              : AppColors.border,
          child: done
              ? const Icon(Icons.check, color: Colors.white, size: 18)
              : Text(
                  '${step + 1}',
                  style: TextStyle(
                    color: active ? Colors.white : AppColors.textSecondary,
                  ),
                ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontWeight: active || done ? FontWeight.bold : FontWeight.normal,
            color: active || done
                ? AppColors.textPrimary
                : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // ─── شاشة استرجاع النسخة الاحتياطية ───

  Widget _restoreBackupStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // عنوان الاسترجاع
        Text(
          'استرجاع نسخة احتياطية',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'اختر ملف نسخة احتياطية لاسترجاع بياناتك',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),

        // بطاقة اختيار الملف
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.05),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(Icons.backup_outlined, size: 48, color: AppColors.accent),
              const SizedBox(height: 12),
              Text(
                'اختر ملف النسخة الاحتياطية',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),

              // زر اختيار الملف
              OutlinedButton.icon(
                onPressed: _isValidating || _isRestoring
                    ? null
                    : _pickBackupFile,
                icon: _isValidating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.folder_open),
                label: const Text('اختيار ملف النسخة الاحتياطية'),
              ),
            ],
          ),
        ),

        // عرض معلومات الملف المختار
        if (_selectedBackupPath != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _isValidBackup
                  ? AppColors.success.withValues(alpha: 0.05)
                  : AppColors.danger.withValues(alpha: 0.05),
              border: Border.all(
                color: _isValidBackup
                    ? AppColors.success.withValues(alpha: 0.3)
                    : AppColors.danger.withValues(alpha: 0.3),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  _isValidBackup ? Icons.check_circle : Icons.error,
                  color: _isValidBackup ? AppColors.success : AppColors.danger,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedBackupName ?? 'ملف',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isValidBackup
                            ? 'ملف صالح — جاهز للاسترجاع'
                            : 'ملف غير صالح',
                        style: TextStyle(
                          color: _isValidBackup
                              ? AppColors.success
                              : AppColors.danger,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],

        // عرض الخطأ
        if (_restoreError != null) ...[
          const SizedBox(height: 16),
          _restoreErrorBanner(),
        ],

        // زر الاسترجاع
        if (_isValidBackup) ...[
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _isRestoring ? null : _performRestore,
            icon: _isRestoring
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.restore),
            label: const Text('استعادة'),
          ),
        ],

        const SizedBox(height: 16),
        // زر العودة لشاشة الترحيب
        TextButton(
          onPressed: _isRestoring
              ? null
              : () => setState(() {
                  _mode = _SetupMode.welcome;
                  _selectedBackupPath = null;
                  _selectedBackupName = null;
                  _isValidBackup = false;
                  _restoreError = null;
                }),
          child: const Text('العودة'),
        ),
      ],
    );
  }

  Widget _restoreErrorBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _restoreError!,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  // ─── شاشة الخطوات (الشركة + المدير) ───

  Widget _errorBanner() {
    return Column(
      children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.error_outline,
                color: AppColors.danger,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _companyStep() {
    return Form(
      key: _companyFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _companyName,
            decoration: const InputDecoration(
              labelText: 'اسم الشركة *',
              prefixIcon: Icon(Icons.business),
              isDense: true,
            ),
            validator: (v) => Validators.required(v, field: 'اسم الشركة'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _companyPhone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'الهاتف',
              prefixIcon: Icon(Icons.phone),
              isDense: true,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _companyAddress,
            decoration: const InputDecoration(
              labelText: 'العنوان',
              prefixIcon: Icon(Icons.location_on),
              isDense: true,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _commercialRegister,
            decoration: const InputDecoration(
              labelText: 'السجل التجاري',
              prefixIcon: Icon(Icons.receipt),
              isDense: true,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _currency,
            decoration: const InputDecoration(
              labelText: 'العملة',
              prefixIcon: Icon(Icons.attach_money),
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(value: 'EGP', child: Text('جنيه مصري (EGP)')),
              DropdownMenuItem(value: 'SAR', child: Text('ريال سعودي (SAR)')),
              DropdownMenuItem(value: 'USD', child: Text('دولار (USD)')),
              DropdownMenuItem(value: 'AED', child: Text('درهم (AED)')),
            ],
            onChanged: (v) => setState(() => _currency = v ?? 'EGP'),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              TextButton(
                onPressed: () => setState(() {
                  _mode = _SetupMode.welcome;
                  _error = null;
                }),
                child: const Text('العودة'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () {
                  if (_companyFormKey.currentState!.validate()) {
                    setState(() {
                      _step = 1;
                      _error = null;
                    });
                  }
                },
                icon: const Icon(Icons.arrow_forward),
                label: const Text('التالي'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _adminStep() {
    return Form(
      key: _adminFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _adminFullName,
            decoration: const InputDecoration(
              labelText: 'الاسم الكامل *',
              prefixIcon: Icon(Icons.person),
              isDense: true,
            ),
            validator: (v) => Validators.required(v, field: 'الاسم الكامل'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _adminUsername,
            decoration: const InputDecoration(
              labelText: 'اسم المستخدم *',
              prefixIcon: Icon(Icons.alternate_email),
              isDense: true,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'اسم المستخدم مطلوب';
              if (v.trim().length < 3) return 'يجب أن تكون 3 أحرف على الأقل';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _adminPassword,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'كلمة المرور *',
              prefixIcon: Icon(Icons.lock),
              isDense: true,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'كلمة المرور مطلوبة';
              if (v.length < 4) return 'يجب أن تكون 4 أحرف على الأقل';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _adminConfirmPassword,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'تأكيد كلمة المرور *',
              prefixIcon: Icon(Icons.lock_outline),
              isDense: true,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'تأكيد كلمة المرور مطلوب';
              if (v != _adminPassword.text) return 'كلمتا المرور غير متطابقتين';
              return null;
            },
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              TextButton(
                onPressed: () => setState(() {
                  _step = 0;
                  _error = null;
                }),
                child: const Text('السابق'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _saving ? null : _completeSetup,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check),
                label: const Text('إكمال الإعداد'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
