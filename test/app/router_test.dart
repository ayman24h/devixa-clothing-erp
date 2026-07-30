import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/app/router.dart';

void main() {
  group('sidebar route mapping', () {
    test('maps implemented sidebar items to routes', () {
      expect(sidebarRouteForIndex(0), AppRoutes.dashboard);
      expect(sidebarRouteForIndex(1), AppRoutes.sales);
      expect(sidebarRouteForIndex(2), AppRoutes.invoices);
      expect(sidebarRouteForIndex(3), AppRoutes.returns);
      expect(sidebarRouteForIndex(4), AppRoutes.installments);
      expect(sidebarRouteForIndex(5), AppRoutes.customers);
      expect(sidebarRouteForIndex(6), AppRoutes.products);
      expect(sidebarRouteForIndex(7), AppRoutes.inventory);
      expect(sidebarRouteForIndex(8), AppRoutes.suppliers);
      expect(sidebarRouteForIndex(9), AppRoutes.purchases);
      expect(sidebarRouteForIndex(10), AppRoutes.expenses);
      expect(sidebarRouteForIndex(11), AppRoutes.reports);
      expect(sidebarRouteForIndex(12), AppRoutes.users);
      expect(sidebarRouteForIndex(13), AppRoutes.settings);
    });

    test('returns null for unsupported sidebar items', () {
      expect(sidebarRouteForIndex(99), isNull);
    });
  });

  group('route decision', () {
    test('redirects first run to setup screen', () {
      expect(
        resolveRouteDecision(
          isLoggedIn: false,
          setupRequired: true,
          currentLocation: AppRoutes.login,
        ),
        AppRoutes.setup,
      );
    });

    test('redirects authenticated user away from login', () {
      expect(
        resolveRouteDecision(
          isLoggedIn: true,
          setupRequired: false,
          currentLocation: AppRoutes.login,
        ),
        AppRoutes.dashboard,
      );
    });

    test('resolves splash location to dashboard when logged in', () {
      expect(
        resolveRouteDecision(
          isLoggedIn: true,
          setupRequired: false,
          currentLocation: AppRoutes.splash,
        ),
        AppRoutes.dashboard,
      );
    });

    test('resolves splash location to login when not logged in', () {
      expect(
        resolveRouteDecision(
          isLoggedIn: false,
          setupRequired: false,
          currentLocation: AppRoutes.splash,
        ),
        AppRoutes.login,
      );
    });
  });
}
