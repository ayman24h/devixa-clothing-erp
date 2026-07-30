import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:devixa_erp_system/core/services/license_service.dart';

/// صفحة التفعيل — تظهر عند أول تشغيل أو لو التطبيق اتنقل لجهاز تاني.
///
/// تعرض كود الطلب (Request Code) للمستخدم، ويُدخل كود التفعيل.
class ActivationPage extends ConsumerStatefulWidget {
  final VoidCallback? onActivated;

  const ActivationPage({super.key, this.onActivated});

  @override
  ConsumerState<ActivationPage> createState() => _ActivationPageState();
}

class _ActivationPageState extends ConsumerState<ActivationPage> {
  String _requestCode = '';
  final _activationController = TextEditingController();
  bool _isLoading = true;
  bool _isActivating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRequestCode();
  }

  Future<void> _loadRequestCode() async {
    final code = await LicenseService.generateRequestCode();
    if (mounted) {
      setState(() {
        _requestCode = code;
        _isLoading = false;
      });
    }
  }

  Future<void> _activate() async {
    final code = _activationController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'من فضلك أدخل كود التفعيل');
      return;
    }

    setState(() {
      _isActivating = true;
      _error = null;
    });

    final success = await LicenseService.activate(code);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تفعيل التطبيق بنجاح! ✅'),
            backgroundColor: Colors.green,
          ),
        );
        // إعادة فحص الترخيص
        widget.onActivated?.call();
      } else {
        setState(() {
          _isActivating = false;
          _error = 'كود التفعيل غير صحيح. تأكد من الكود وحاول مرة أخرى.';
        });
      }
    }
  }

  @override
  void dispose() {
    _activationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // أيقونة القفل
                  Icon(
                    Icons.lock_outline,
                    size: 72,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),

                  // العنوان
                  Text(
                    'تفعيل التطبيق',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'التطبيق مرتبط بجهاز محدد. يجب تفعيله على هذا الجهاز.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),

                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    // كود الطلب
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'كود الطلب (Request Code)',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            _requestCode,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'أرسل هذا الكود للمطور للحصول على كود التفعيل',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: _requestCode),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم نسخ الكود'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('نسخ الكود'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // حقل كود التفعيل
                    TextField(
                      controller: _activationController,
                      decoration: InputDecoration(
                        labelText: 'كود التفعيل (Activation Code)',
                        hintText: 'XXXX-XXXX-XXXX-XXXX',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.key),
                        errorText: _error,
                      ),
                      textCapitalization: TextCapitalization.characters,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 18,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // زر التفعيل
                    FilledButton(
                      onPressed: _isActivating ? null : _activate,
                      child: _isActivating
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('تفعيل'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
