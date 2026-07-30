import 'package:devixa_erp_system/core/errors/failures.dart';
import 'package:devixa_erp_system/core/helpers/password_hasher.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/features/authentication/data/repository_impl/auth_repository_impl.dart';
import 'package:devixa_erp_system/features/authentication/domain/entities/auth_user.dart';
import 'package:devixa_erp_system/features/authentication/domain/repositories/auth_repository.dart';
import 'package:devixa_erp_system/features/authentication/domain/usecases/login_usecase.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/test_database.dart';

/// Mock implementation of [AuthRepository] for unit testing [LoginUseCase].
class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('LoginUseCase', () {
    late MockAuthRepository mockRepo;
    late LoginUseCase useCase;

    setUp(() {
      mockRepo = MockAuthRepository();
      useCase = LoginUseCase(mockRepo);
    });

    test('successful login returns Success with AuthUser', () async {
      // Arrange
      const authUser = AuthUser(
        id: 1,
        username: 'testuser',
        fullName: 'Test User',
        branchId: null,
        permissions: ['sales_view'],
      );
      when(
        () => mockRepo.login('testuser', 'password123'),
      ).thenAnswer((_) async => const Success(authUser));

      // Act
      final result = await useCase('testuser', 'password123');

      // Assert
      expect(result.isSuccess, true);
      final user = (result as Success<AuthUser>).data;
      expect(user.id, 1);
      expect(user.username, 'testuser');
      expect(user.fullName, 'Test User');
      verify(() => mockRepo.login('testuser', 'password123')).called(1);
    });

    test('wrong password returns Error(AuthFailure)', () async {
      // Arrange
      when(() => mockRepo.login('testuser', 'wrongpass')).thenAnswer(
        (_) async => const Error(AuthFailure('كلمة المرور غير صحيحة')),
      );

      // Act
      final result = await useCase('testuser', 'wrongpass');

      // Assert
      expect(result.isSuccess, false);
      final error = result as Error<AuthUser>;
      expect(error.failure, isA<AuthFailure>());
      verify(() => mockRepo.login('testuser', 'wrongpass')).called(1);
    });

    test('non-existent user returns Error(AuthFailure)', () async {
      // Arrange
      when(() => mockRepo.login('ghost', 'password')).thenAnswer(
        (_) async => const Error(AuthFailure('اسم المستخدم غير موجود')),
      );

      // Act
      final result = await useCase('ghost', 'password');

      // Assert
      expect(result.isSuccess, false);
      final error = result as Error<AuthUser>;
      expect(error.failure, isA<AuthFailure>());
      verify(() => mockRepo.login('ghost', 'password')).called(1);
    });

    test('inactive user returns Error(AuthFailure)', () async {
      // Arrange
      when(() => mockRepo.login('inactive', 'password')).thenAnswer(
        (_) async => const Error(AuthFailure('هذا الحساب غير مفعّل')),
      );

      // Act
      final result = await useCase('inactive', 'password');

      // Assert
      expect(result.isSuccess, false);
      final error = result as Error<AuthUser>;
      expect(error.failure, isA<AuthFailure>());
      verify(() => mockRepo.login('inactive', 'password')).called(1);
    });

    test(
      'empty username returns Error(ValidationFailure) without calling repository',
      () async {
        // Act
        final result = await useCase('', 'password');

        // Assert
        expect(result.isSuccess, false);
        final error = result as Error<AuthUser>;
        expect(error.failure, isA<ValidationFailure>());
        verifyNever(() => mockRepo.login(any(), any()));
      },
    );

    test(
      'whitespace-only username returns Error(ValidationFailure) without calling repository',
      () async {
        // Act
        final result = await useCase('   ', 'password');

        // Assert
        expect(result.isSuccess, false);
        final error = result as Error<AuthUser>;
        expect(error.failure, isA<ValidationFailure>());
        verifyNever(() => mockRepo.login(any(), any()));
      },
    );

    test(
      'empty password returns Error(ValidationFailure) without calling repository',
      () async {
        // Act
        final result = await useCase('testuser', '');

        // Assert
        expect(result.isSuccess, false);
        final error = result as Error<AuthUser>;
        expect(error.failure, isA<ValidationFailure>());
        verifyNever(() => mockRepo.login(any(), any()));
      },
    );

    test('trims username before passing to repository', () async {
      // Arrange
      const authUser = AuthUser(
        id: 1,
        username: 'testuser',
        fullName: 'Test User',
        branchId: null,
        permissions: [],
      );
      when(
        () => mockRepo.login('testuser', 'password'),
      ).thenAnswer((_) async => const Success(authUser));

      // Act
      final result = await useCase('  testuser  ', 'password');

      // Assert
      expect(result.isSuccess, true);
      // Verify the repository received the trimmed username
      verify(() => mockRepo.login('testuser', 'password')).called(1);
    });
  });

  // Integration tests with a real in-memory database
  group('LoginUseCase integration (real database)', () {
    late AppDatabase db;
    late AuthRepositoryImpl authRepo;
    late LoginUseCase useCase;

    setUp(() {
      db = createTestDatabase();
      authRepo = AuthRepositoryImpl(db);
      useCase = LoginUseCase(authRepo);
    });

    tearDown(() async => await db.close());

    test('successful login returns Success with AuthUser', () async {
      // Arrange: insert a test user with a known password hash
      final password = 'mypassword';
      final hash = PasswordHasher.hash(password);
      await insertTestUser(
        db,
        username: 'activeuser',
        fullName: 'Active User',
        passwordHash: hash,
      );

      // Act
      final result = await useCase('activeuser', password);

      // Assert
      expect(result.isSuccess, true);
      final user = (result as Success<AuthUser>).data;
      expect(user.username, 'activeuser');
      expect(user.fullName, 'Active User');
      expect(user.permissions, isEmpty);
    });

    test('wrong password returns Error(AuthFailure)', () async {
      // Arrange
      final hash = PasswordHasher.hash('correctpass');
      await insertTestUser(
        db,
        username: 'testuser',
        fullName: 'Test User',
        passwordHash: hash,
      );

      // Act
      final result = await useCase('testuser', 'wrongpass');

      // Assert
      expect(result.isSuccess, false);
      expect((result as Error<AuthUser>).failure, isA<AuthFailure>());
    });

    test('non-existent user returns Error(AuthFailure)', () async {
      // Act
      final result = await useCase('ghostuser', 'password');

      // Assert
      expect(result.isSuccess, false);
      expect((result as Error<AuthUser>).failure, isA<AuthFailure>());
    });

    test('inactive user returns Error(AuthFailure)', () async {
      // Arrange: insert a user and then set status to inactive
      final userId = await insertTestUser(
        db,
        username: 'inactiveuser',
        fullName: 'Inactive User',
        passwordHash: PasswordHasher.hash('password'),
      );
      await (db.update(db.users)..where((u) => u.id.equals(userId))).write(
        const UsersCompanion(status: Value('inactive')),
      );

      // Act
      final result = await useCase('inactiveuser', 'password');

      // Assert
      expect(result.isSuccess, false);
      expect((result as Error<AuthUser>).failure, isA<AuthFailure>());
    });
  });
}
