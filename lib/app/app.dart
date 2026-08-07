/// Main root widget for Devixa ERP application.
///
/// Configures MaterialApp with GoRouter navigation ([appRouterProvider]), light and dark themes via [AppTheme],
/// Arabic RTL localization delegates, desktop window frame listener locks, and gating via software licensing status ([LicenseService]).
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

/// Root Application Widget.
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

  /// Prevents unmaximizing window frame to enforce fixed fullscreen desktop layout.
  @override
  void onWindowUnmaximize() async {
    await windowManager.maximize();
  }

  /// Restores window frame to maximized state upon un-minimizing.
  @override
  void onWindowRestore() async {
    final isMinimized = await windowManager.isMinimized();
    if (!isMinimized) {
      await windowManager.maximize();
    }
  }

  /// Asynchronously validates application license status via [LicenseService].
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

  /// Evaluates license verification status to display loading, activation UI, or router child.
  Widget _buildBody(BuildContext context, Widget? child) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_isLicensed != true) {
      // Application is unactivated/unlicensed: render activation page
      return ActivationPage(
        onActivated: _checkLicense,
      );
    }

    // Application is properly licensed: display normal router layout
    return child ?? const SizedBox.shrink();
  }
}

