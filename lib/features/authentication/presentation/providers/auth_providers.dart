import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/first_run_service.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/auth_repository_impl.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login_usecase.dart';

/// موفّر مستودع المصادقة (يعتمد على قاعدة البيانات من GetIt).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(sl<AppDatabase>());
});

/// التحقق إذ ا كان النظام يحتاج إعداد أولي.
/// يتحقق من علمة إكمال الإعداد الأولي + وجود مستخدمين كfallback.
final isSetupRequiredProvider = FutureProvider<bool>((ref) async {
  final db = sl<AppDatabase>();
  // التحقق من علمة إكمال الإعداد الأولي + وجود مستخدمين
  final completed = await FirstRunService.isFirstRunCompleted();
  if (completed) return false;
  return await db.usersDao.isDatabaseEmpty();
});

final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(ref.watch(authRepositoryProvider));
});

/// حالة المصادقة.
class AuthState {
  const AuthState({this.user, this.isLoading = false, this.error});

  final AuthUser? user;
  final bool isLoading;
  final String? error;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AuthUser? user,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// المتحكم في المصادقة (Riverpod 3.0 Notifier).
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  LoginUseCase get _loginUseCase => ref.read(loginUseCaseProvider);

  bool get isAuthenticated => state.isAuthenticated;
  AuthUser? get currentUser => state.user;

  Future<bool> login(String username, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _loginUseCase(username, password);
    return result.when(
      success: (user) {
        state = state.copyWith(user: user, isLoading: false);
        AuditService.log(
          action: 'تسجيل دخول للنظام',
          module: 'المستخدمون',
          userId: user.id,
          branchId: user.branchId,
          affectedRecord: 'User #${user.id} (${user.username})',
          newValue: 'تسجيل دخول ناجح',
        );
        return true;
      },
      failure: (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        AuditService.log(
          action: 'محاولة تسجيل دخول فاشلة',
          module: 'المستخدمون',
          affectedRecord: 'Username: $username',
          newValue: failure.message,
        );
        return false;
      },
    );
  }

  void logout() {
    final u = state.user;
    if (u != null) {
      AuditService.log(
        action: 'تسجيل خروج من النظام',
        module: 'المستخدمون',
        userId: u.id,
        branchId: u.branchId,
        affectedRecord: 'User #${u.id} (${u.username})',
        newValue: 'تسجيل خروج',
      );
    }
    state = const AuthState();
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
