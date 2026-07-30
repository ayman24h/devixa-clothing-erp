import '../../../../core/utils/result.dart';
import '../entities/user_entity.dart';

abstract class UsersRepository {
  Future<Result<List<UserEntity>>> getUsers();
  Future<Result<List<RoleEntity>>> getRoles();
  Future<Result<int>> createUser({
    required String username,
    required String password,
    required String fullName,
    String? phone,
    String? email,
    int? branchId,
    required int roleId,
  });
  Future<Result<bool>> updateUser({
    required int id,
    required String fullName,
    String? phone,
    String? email,
    int? branchId,
    required int roleId,
    String? password,
  });
  Future<Result<bool>> archiveUser(int id);
}
