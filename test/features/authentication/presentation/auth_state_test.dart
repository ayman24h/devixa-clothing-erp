import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/features/authentication/domain/entities/auth_user.dart';
import 'package:devixa_erp_system/features/authentication/presentation/providers/auth_providers.dart';

void main() {
  group('AuthState', () {
    test(
      'initial state has user null, isLoading false, error null, isAuthenticated false',
      () {
        const state = AuthState();

        expect(state.user, isNull);
        expect(state.isLoading, isFalse);
        expect(state.error, isNull);
        expect(state.isAuthenticated, isFalse);
      },
    );

    test('copyWith with user sets user and isAuthenticated becomes true', () {
      const state = AuthState();
      final user = AuthUser(
        id: 1,
        username: 'admin',
        fullName: 'Admin User',
        branchId: 1,
        permissions: ['users_view'],
      );

      final updated = state.copyWith(user: user);

      expect(updated.user, isNotNull);
      expect(updated.user!.username, 'admin');
      expect(updated.isAuthenticated, isTrue);
    });

    test('copyWith with isLoading sets isLoading to true', () {
      const state = AuthState();

      final updated = state.copyWith(isLoading: true);

      expect(updated.isLoading, isTrue);
    });

    test('copyWith with error sets error message', () {
      const state = AuthState();

      final updated = state.copyWith(error: 'Invalid credentials');

      expect(updated.error, 'Invalid credentials');
    });

    test('copyWith with clearError sets error to null', () {
      const state = AuthState(error: 'Some error');

      final updated = state.copyWith(clearError: true);

      expect(updated.error, isNull);
    });

    test(
      'copyWith with clearUser sets user to null and isAuthenticated to false',
      () {
        final user = AuthUser(
          id: 1,
          username: 'admin',
          fullName: 'Admin User',
          branchId: 1,
          permissions: [],
        );
        final state = AuthState(user: user);

        expect(state.isAuthenticated, isTrue);

        final updated = state.copyWith(clearUser: true);

        expect(updated.user, isNull);
        expect(updated.isAuthenticated, isFalse);
      },
    );

    test('copyWith preserves unchanged fields', () {
      final user = AuthUser(
        id: 1,
        username: 'admin',
        fullName: 'Admin User',
        branchId: 1,
        permissions: [],
      );
      final state = AuthState(user: user, isLoading: true, error: 'err');

      final updated = state.copyWith(isLoading: false);

      expect(updated.user, isNotNull);
      expect(updated.user!.username, 'admin');
      expect(updated.isLoading, isFalse);
      expect(updated.error, 'err');
      expect(updated.isAuthenticated, isTrue);
    });

    test('copyWith clearError does not affect other fields', () {
      final user = AuthUser(
        id: 1,
        username: 'admin',
        fullName: 'Admin User',
        branchId: 1,
        permissions: [],
      );
      final state = AuthState(user: user, isLoading: true, error: 'err');

      final updated = state.copyWith(clearError: true);

      expect(updated.user, isNotNull);
      expect(updated.isLoading, isTrue);
      expect(updated.error, isNull);
    });

    test('copyWith clearUser does not affect other fields', () {
      const state = AuthState(isLoading: true, error: 'err');

      final updated = state.copyWith(clearUser: true);

      expect(updated.user, isNull);
      expect(updated.isLoading, isTrue);
      expect(updated.error, 'err');
      expect(updated.isAuthenticated, isFalse);
    });
  });
}
