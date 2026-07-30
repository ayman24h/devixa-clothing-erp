import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/users_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/users_repository.dart';

final usersRepositoryProvider = Provider<UsersRepository>((ref) {
  return UsersRepositoryImpl(sl<AppDatabase>());
});

final usersListProvider = FutureProvider.autoDispose<List<UserEntity>>((ref) async {
  final result = await ref.watch(usersRepositoryProvider).getUsers();
  return result.when(success: (l) => l, failure: (f) => throw Exception(f.message));
});

final rolesListProvider = FutureProvider.autoDispose<List<RoleEntity>>((ref) async {
  final result = await ref.watch(usersRepositoryProvider).getRoles();
  return result.when(success: (l) => l, failure: (f) => throw Exception(f.message));
});
