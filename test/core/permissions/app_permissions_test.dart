import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/permissions/app_permissions.dart';

void main() {
  group('AppPermissions Tests', () {
    test('adminPermissions should contain all system permission keys', () {
      expect(AppPermissions.adminPermissions, isNotEmpty);
      expect(AppPermissions.adminPermissions, contains(AppPermissions.dashboardView));
      expect(AppPermissions.adminPermissions, contains(AppPermissions.salesCreate));
      expect(AppPermissions.adminPermissions, contains(AppPermissions.usersDelete));
    });

    test('salesUserPermissions should be a subset of adminPermissions', () {
      for (final perm in AppPermissions.salesUserPermissions) {
        expect(AppPermissions.adminPermissions, contains(perm));
      }
    });

    test('hasPermission should return true when user possesses permission', () {
      final userPermissions = [AppPermissions.salesView, AppPermissions.salesCreate];
      expect(AppPermissions.hasPermission(userPermissions, AppPermissions.salesView), isTrue);
      expect(AppPermissions.hasPermission(userPermissions, AppPermissions.usersDelete), isFalse);
    });

    test('isAdmin should accurately identify system admin role permissions', () {
      expect(AppPermissions.isAdmin(AppPermissions.adminPermissions), isTrue);
      expect(AppPermissions.isAdmin(AppPermissions.salesUserPermissions), isFalse);
    });

    test('rolePermissions map should correctly map system roles', () {
      expect(AppPermissions.rolePermissions['system_admin'], equals(AppPermissions.adminPermissions));
      expect(AppPermissions.rolePermissions['sales_employee'], equals(AppPermissions.salesUserPermissions));
    });
  });
}
