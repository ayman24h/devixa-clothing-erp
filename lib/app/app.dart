import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:window_manager/window_manager.dart';

import '../core/services/license_service.dart';
import '../features/activation/presentation/pages/activation_page.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';

/// جذر التطبيق - يضبط الثيم و اللغة (عربي RTL) و التوجيه.
/// يتحقق من الترخيص قبل عرض التطبيق.
class DevixaErpApp extends ConsumerStatefulWidget {
  const DevixaErpApp({super.key});

  @override
  ConsumerState<DevixaErpApp> createState() => _DevixaErpAppState();
}

class _DevixaErpAppState extends ConsumerState<DevixaErpApp> with WindowListener {
  bool? _isLicensed;
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _checkLicense();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowUnmaximize() async {
    await windowManager.maximize();
  }

  @override
  void onWindowRestore() async {
    final isMinimized = await windowManager.isMinimized();
    if (!isMinimized) {
      await windowManager.maximize();
    }
  }

  Future<void> _checkLicense() async {
    final licensed = await LicenseService.isLicensed();
    if (mounted) {
      setState(() {
        _isLicensed = licensed;
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeProvider = p.Provider.of<ThemeProvider>(context);

    return MaterialApp.router(
      title: 'Devixa ERP System',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeProvider.themeMode,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: _buildBody(context, child),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, Widget? child) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_isLicensed != true) {
      // التطبيق غير مفعّل — عرض صفحة التفعيل
      return ActivationPage(
        onActivated: _checkLicense,
      );
    }

    // التطبيق مفعّل — عرض التطبيق الطبيعي
    return child ?? const SizedBox.shrink();
  }
}
