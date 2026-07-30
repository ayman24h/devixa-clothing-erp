import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/license_service.dart';
import 'settings_common.dart';

/// الترخيص والتفعيل — عرض كود الطلب وحالة الترخيص وإدخال كود التفعيل.
class LicenseTab extends ConsumerStatefulWidget {
  const LicenseTab({super.key});
  @override
  ConsumerState<LicenseTab> createState() => _LicenseTabState();
}

class _LicenseTabState extends ConsumerState<LicenseTab> {
  final _activationCtrl = TextEditingController();
  String _requestCode = '...';
  bool _licensed = false;
  bool _loading = true;
  bool _activating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _activationCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final code = await LicenseService.generateRequestCode();
    final licensed = await LicenseService.isLicensed();
    if (!mounted) return;
    setState(() {
      _requestCode = code;
      _licensed = licensed;
      _loading = false;
    });
  }

  Future<void> _activate() async {
    setState(() => _activating = true);
    final ok = await LicenseService.activate(_activationCtrl.text.trim());
    if (!mounted) return;
    setState(() => _activating = false);
    if (ok) {
      await _load();
      _snack('تم التفعيل بنجاح', AppColors.success);
    } else {
      _snack('كود التفعيل غير صحيح', AppColors.danger);
    }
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
                title: 'الترخيص والتفعيل',
                subtitle: 'حالة ترخيص التطبيق على هذا الجهاز',
                icon: Icons.verified_user_outlined,
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(
                        _licensed ? Icons.check_circle : Icons.error_outline,
                        color: _licensed ? AppColors.success : AppColors.warning,
                        size: 32,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _licensed ? 'مفعّل' : 'غير مفعّل',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _licensed
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ),
                            Text(
                              _licensed
                                  ? 'هذا الجهاز مرخّص لاستخدام التطبيق'
                                  : 'أدخل كود التفعيل لتفعيل التطبيق',
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (_licensed)
                        SettingsBadge('نشط', color: AppColors.success),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'كود الطلب (Request Code)',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              _requestCode,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'نسخ',
                            icon: const Icon(Icons.copy, size: 20),
                            onPressed: () {
                              Clipboard.setData(
                                  ClipboardData(text: _requestCode));
                              _snack('تم نسخ كود الطلب', AppColors.info);
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 32),
                      const Text(
                        'كود التفعيل (Activation Code)',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _activationCtrl,
                        enabled: !_licensed,
                        decoration: const InputDecoration(
                          hintText: 'XXXX-XXXX-XXXX-XXXX',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.icon(
                          onPressed:
                              (_licensed || _activating) ? null : _activate,
                          icon: _activating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.key),
                          label: const Text('تفعيل'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
