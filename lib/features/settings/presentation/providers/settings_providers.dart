import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/settings_repository_impl.dart';
import '../../domain/entities/settings_entities.dart';
import '../../domain/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(sl<AppDatabase>());
});

// ---- AppSettings ----

final appSettingsProvider =
    FutureProvider.autoDispose<AppSettingsEntity?>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  final result = await repo.getSettings();
  return result.when(
    success: (settings) => settings,
    failure: (f) => throw Exception(f.message),
  );
});

// ---- PrintTemplates ----

final printTemplatesProvider =
    FutureProvider.autoDispose<List<PrintTemplateEntity>>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  final result = await repo.getPrintTemplates();
  return result.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});

// ---- BarcodeTemplates ----

final barcodeTemplatesProvider =
    FutureProvider.autoDispose<List<BarcodeTemplateEntity>>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  final result = await repo.getBarcodeTemplates();
  return result.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});

// ---- Backups ----

final backupsProvider =
    FutureProvider.autoDispose<List<BackupEntity>>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  final result = await repo.getBackups();
  return result.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});
