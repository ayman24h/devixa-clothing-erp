import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../data/repository_impl/dashboard_repository_impl.dart';
import '../../domain/entities/dashboard_data.dart';
import '../../domain/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(sl<AppDatabase>());
});

/// الفرع المختار حالياً (مدير النظام يمكنه التبديل؛ null = كل الفروع).
class SelectedBranch extends Notifier<int?> {
  @override
  int? build() => ref.watch(authControllerProvider).user?.branchId;

  void select(int? branchId) => state = branchId;
}

final selectedBranchProvider =
    NotifierProvider<SelectedBranch, int?>(SelectedBranch.new);

/// بيانات لوحة التحكم (تُحمَّل من قاعدة البيانات، قابلة للتحديث).
final dashboardDataProvider =
    FutureProvider.autoDispose<DashboardData>((ref) async {
  final repo = ref.watch(dashboardRepositoryProvider);
  final branchId = ref.watch(selectedBranchProvider);
  final result = await repo.getDashboardData(branchId);
  return result.when(
    success: (data) => data,
    failure: (failure) => throw Exception(failure.message),
  );
});
