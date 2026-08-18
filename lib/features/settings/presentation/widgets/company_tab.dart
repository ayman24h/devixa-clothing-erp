import 'dart:convert';
import 'dart:io' as io;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../shared/widgets/safe_image.dart';
import '../../domain/entities/settings_entities.dart';
import '../providers/settings_providers.dart';
import 'settings_common.dart';

/// إعدادات بيانات الشركة (سجل واحد).
class CompanyTab extends ConsumerStatefulWidget {
  const CompanyTab({super.key});
  @override
  ConsumerState<CompanyTab> createState() => _CompanyTabState();
}

class _CompanyTabState extends ConsumerState<CompanyTab> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _commercialRegister = TextEditingController();
  String _currency = 'EGP';
  String? _logoPath;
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
    _commercialRegister.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = ref.read(settingsRepositoryProvider);
    final result = await repo.getSettings();
    result.when(
      success: (s) {
        if (s == null) return;
        _name.text = s.companyName;
        _phone.text = s.phone ?? '';
        _address.text = s.address ?? '';
        _commercialRegister.text = s.commercialRegister ?? '';
        _currency = s.currency;
        _logoPath = s.logo;
      },
      failure: (_) {},
    );
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickLogo() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: kIsWeb,
      );
      if (result == null || result.files.isEmpty) return;

      if (kIsWeb) {
        final fileBytes = result.files.single.bytes;
        if (fileBytes != null) {
          final ext = result.files.single.extension ?? 'png';
          final base64String = base64Encode(fileBytes);
          setState(() {
            _logoPath = 'data:image/$ext;base64,$base64String';
          });
        }
      } else {
        final pickedPath = result.files.single.path;
        if (pickedPath == null || pickedPath.isEmpty) return;

        try {
          final appDir = await getApplicationDocumentsDirectory();
          final ext = path.extension(pickedPath);
          final fileName = 'company_logo_${DateTime.now().millisecondsSinceEpoch}$ext';
          final targetPath = path.join(appDir.path, fileName);
          final savedFile = await io.File(pickedPath).copy(targetPath);
          setState(() {
            _logoPath = savedFile.path;
          });
        } catch (_) {
          setState(() {
            _logoPath = pickedPath;
          });
        }
      }
    } catch (e) {
      _snack('تعذر اختيار الصورة: $e', AppColors.danger);
    }
  }

  void _removeLogo() {
    setState(() {
      _logoPath = '';
    });
  }

  Widget _buildLogoPreview() {
    return SafeImage(
      path: _logoPath ?? '',
      fit: BoxFit.cover,
      fallbackWidget: Image.asset(
        'assets/images/app_icon.png',
        fit: BoxFit.cover,
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final repo = ref.read(settingsRepositoryProvider);
    final current = await repo.getSettings();
    await current.when(
      success: (s) async {
        final base = s ?? const AppSettingsEntity();
        final res = await repo.updateSettings(
          base.copyWith(
            companyName: AppConstants.companyDisplayName(_name.text.trim()),
            logo: _logoPath,
            phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            address: _address.text.trim().isEmpty ? null : _address.text.trim(),
            commercialRegister: _commercialRegister.text.trim().isEmpty
                ? null
                : _commercialRegister.text.trim(),
            currency: _currency,
          ),
        );
        if (!mounted) return;
        setState(() => _saving = false);
        res.when(
          success: (_) {
            ref.invalidate(appSettingsProvider);
            _snack('تم حفظ بيانات وشعار الشركة بنجاح', AppColors.success);
          },
          failure: (f) => _snack(f.message, AppColors.danger),
        );
      },
      failure: (f) {
        if (!mounted) return;
        setState(() => _saving = false);
        _snack(f.message, AppColors.danger);
      },
    );
  }

  void _snack(String msg, Color color) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: color),
      );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SettingsSectionHeader(
                title: 'بيانات الشركة وشعارها',
                subtitle: 'تظهر هذه البيانات وشعار الشركة في رأس الفواتير، الإيصالات، والقائمة الجانبية',
                icon: Icons.business_outlined,
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // الشعار التجاري للشركة
                      Center(
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 100,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                    border: Border.all(
                                      color: AppColors.primary.withValues(alpha: 0.3),
                                      width: 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.08),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: _buildLogoPreview(),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Material(
                                    color: AppColors.primary,
                                    shape: const CircleBorder(),
                                    elevation: 4,
                                    child: InkWell(
                                      onTap: _pickLogo,
                                      customBorder: const CircleBorder(),
                                      child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(
                                          Icons.photo_camera_outlined,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _pickLogo,
                                  icon: const Icon(Icons.upload_file, size: 18),
                                  label: const Text('اختيار شعار'),
                                ),
                                if (_logoPath != null && _logoPath!.trim().isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: _removeLogo,
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppColors.danger, size: 18),
                                    label: const Text('حذف الشعار',
                                        style: TextStyle(color: AppColors.danger)),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'اسم الشركة',
                          isDense: true,
                        ),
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
                        controller: _address,
                        decoration: const InputDecoration(
                          labelText: 'العنوان',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _commercialRegister,
                        decoration: const InputDecoration(
                          labelText: 'السجل التجاري',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _currency,
                        decoration: const InputDecoration(
                          labelText: 'العملة',
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'EGP', child: Text('جنيه مصري (EGP)')),
                          DropdownMenuItem(
                              value: 'SAR', child: Text('ريال سعودي (SAR)')),
                          DropdownMenuItem(value: 'USD', child: Text('دولار (USD)')),
                        ],
                        onChanged: (v) => setState(() => _currency = v ?? 'EGP'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save),
                  label: const Text('حفظ الإعدادات'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
