/// Entry point for the Devixa ERP Desktop Application.
///
/// Handles Flutter framework initialization, desktop window sizing and constraints via `window_manager`,
/// executes application services setup via [AppInitializer], and boots the root widget widget hierarchy
/// wrapped in both [ChangeNotifierProvider] (for Legacy/Theme State) and [ProviderScope] (for Riverpod).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'app/app_initializer.dart';
import 'app/theme/theme_provider.dart';

/// Application entry point function.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize desktop window manager bindings only on non-web platforms
  if (!kIsWeb) {
    await windowManager.ensureInitialized();

    // Configure window size, title, and display state for desktop platforms
    windowManager.waitUntilReadyToShow(
      const WindowOptions(
        title: 'Devixa ERP System',
        center: true,
        size: Size(1366, 768),
        minimumSize: Size(1280, 720),
      ),
      () async {
        await windowManager.maximize();
        await windowManager.setMinimizable(true);
        await windowManager.setResizable(false);
        await windowManager.show();
        await windowManager.focus();
      },
    );
  }

  // Initialize core application dependencies, database, and local settings
  try {
    await AppInitializer.init();
  } catch (e, st) {
    debugPrint('AppInitializer.init() failed: $e\n$st');
    runApp(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SelectableText('Initialization Error:\n$e\n\n$st'),
        ),
      ),
    ));
    return;
  }

  // Launch the Flutter application with Provider & Riverpod dependency injection scopes
  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const ProviderScope(
        child: DevixaErpApp(),
      ),
    ),
  );
}

