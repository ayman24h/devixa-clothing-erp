import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

/// حالة استخدام تسجيل الدخول.
class LoginUseCase {
  LoginUseCase(this._repository);
  final AuthRepository _repository;

  Future<Result<AuthUser>> call(String username, String password) {
    if (username.trim().isEmpty || password.isEmpty) {
      return Future.value(
        const Error(ValidationFailure('اسم المستخدم و كلمة المرور مطلوبان')),
      );
    }
    return _repository.login(username.trim(), password);
  }
}
