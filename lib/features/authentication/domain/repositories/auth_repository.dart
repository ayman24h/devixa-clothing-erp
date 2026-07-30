import '../../../../core/utils/result.dart';
import '../entities/auth_user.dart';

/// عقد المصادقة (Domain).
abstract class AuthRepository {
  Future<Result<AuthUser>> login(String username, String password);
  Future<Result<bool>> changePassword(
      int userId, String oldPassword, String newPassword);
}
