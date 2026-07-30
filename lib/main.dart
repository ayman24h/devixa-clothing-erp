import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'app/app_initializer.dart';
import 'app/theme/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await windowManager.ensureInitialized();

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

  await AppInitializer.init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const ProviderScope(
        child: DevixaErpApp(),
      ),
    ),
  );
}
