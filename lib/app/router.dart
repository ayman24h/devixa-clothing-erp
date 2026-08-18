import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/splash/presentation/pages/splash_page.dart';
import '../features/authentication/presentation/pages/login_page.dart';
import '../features/authentication/presentation/providers/auth_providers.dart';
import '../features/setup/presentation/pages/first_run_setup_page.dart';
import '../features/customers/presentation/pages/customer_form_page.dart';
import '../features/customers/presentation/pages/customer_profile_page.dart';
import '../features/customers/presentation/pages/customers_list_page.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/inventory/presentation/pages/inventory_page.dart';
import '../features/installments/presentation/pages/installments_page.dart';
import '../features/invoices/presentation/pages/invoices_list_page.dart';
import '../features/invoices/presentation/pages/invoice_details_page.dart';
import '../features/sales/presentation/pages/sales_page.dart';
import '../features/products/presentation/pages/product_form_page.dart';
import '../features/products/presentation/pages/products_list_page.dart';
import '../features/serials/presentation/pages/serials_list_page.dart';
import '../features/returns/presentation/pages/returns_list_page.dart';
import '../features/returns/presentation/pages/return_details_page.dart';
import '../features/returns/presentation/pages/return_create_page.dart';
import '../features/suppliers/presentation/pages/suppliers_list_page.dart';
import '../features/suppliers/presentation/pages/supplier_form_page.dart';
import '../features/suppliers/presentation/pages/supplier_details_page.dart';
import '../features/purchases/presentation/pages/purchases_list_page.dart';
import '../features/purchases/presentation/pages/purchase_invoice_page.dart';
import '../features/expenses/presentation/pages/expenses_list_page.dart';
import '../features/expenses/presentation/pages/expense_form_page.dart';
import '../features/reports/presentation/pages/reports_page.dart';
import '../features/users/presentation/pages/users_list_page.dart';
import '../features/users/presentation/pages/user_form_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/vaults/presentation/pages/vaults_page.dart';
import '../features/audit/presentation/pages/audit_page.dart';
import '../features/stocktaking/presentation/pages/stocktaking_page.dart';

/// Route path constants for application navigation.
class AppRoutes {
  AppRoutes._();
  static const String splash = '/';
  static const String login = '/login';
  static const String setup = '/setup';
  static const String dashboard = '/dashboard';
  static const String customers = '/customers';
  static const String customerNew = '/customers/new';
  static const String products = '/products';
  static const String productNew = '/products/new';
  static const String serials = '/serials';
  static const String inventory = '/inventory';
  static const String stocktaking = '/stocktaking';
  static const String sales = '/sales';
  static const String installments = '/installments';
  static const String invoices = '/invoices';
  static const String returns = '/returns';
  static const String suppliers = '/suppliers';
  static const String purchases = '/purchases';
  static const String expenses = '/expenses';
  static const String vaults = '/vaults';
  static const String audit = '/audit';
  static const String reports = '/reports';
  static const String users = '/users';
  static const String settings = '/settings';
}

/// Maps sidebar navigation index to the corresponding route path.
String? sidebarRouteForIndex(int index) {
  return switch (index) {
    0 => AppRoutes.dashboard,
    1 => AppRoutes.sales,
    2 => AppRoutes.invoices,
    3 => AppRoutes.returns,
    4 => AppRoutes.installments,
    5 => AppRoutes.customers,
    6 => AppRoutes.products,
    7 => AppRoutes.inventory,
    8 => AppRoutes.suppliers,
    9 => AppRoutes.purchases,
    10 => AppRoutes.expenses,
    11 => AppRoutes.vaults,
    12 => AppRoutes.reports,
    13 => AppRoutes.settings,
    _ => null,
  };
}

/// Evaluates authentication state, setup requirement, and target location to return route redirects.
String? resolveRouteDecision({
  required bool isLoggedIn,
  required bool setupRequired,
  required String currentLocation,
}) {
  final goingToLogin = currentLocation == AppRoutes.login;
  final goingToSetup = currentLocation == AppRoutes.setup;
  final goingToSplash = currentLocation == AppRoutes.splash;

  if (setupRequired && !goingToSetup) return AppRoutes.setup;
  if (!setupRequired && goingToSetup) return AppRoutes.login;

  if (goingToSplash) {
    return isLoggedIn ? AppRoutes.dashboard : AppRoutes.login;
  }

  if (!isLoggedIn && !goingToLogin && !goingToSetup) return AppRoutes.login;
  if (isLoggedIn && goingToLogin) return AppRoutes.dashboard;
  return null;
}

/// Central Riverpod Provider exposing the configured [GoRouter] instance with authentication route guards.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) async {
      if (state.matchedLocation == AppRoutes.splash) {
        return null;
      }
      final isLoggedIn = ref.read(authControllerProvider).isAuthenticated;
      final setupRequired = await ref.read(isSetupRequiredProvider.future);

      return resolveRouteDecision(
        isLoggedIn: isLoggedIn,
        setupRequired: setupRequired,
        currentLocation: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.setup,
        builder: (context, state) => const FirstRunSetupPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => const DashboardPage(),
      ),
      // ----- Customers -----
      GoRoute(
        path: AppRoutes.customers,
        builder: (context, state) => const CustomersListPage(),
      ),
      GoRoute(
        path: '/customers/new',
        builder: (context, state) => const CustomerFormPage(),
      ),
      GoRoute(
        path: '/customers/:id',
        builder: (context, state) => CustomerProfilePage(
          customerId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/customers/:id/edit',
        builder: (context, state) => CustomerFormPage(
          customerId: int.parse(state.pathParameters['id']!),
        ),
      ),
      // ----- Products -----
      GoRoute(
        path: AppRoutes.products,
        builder: (context, state) => const ProductsListPage(),
      ),
      GoRoute(
        path: '/products/new',
        builder: (context, state) => const ProductFormPage(),
      ),
      GoRoute(
        path: '/products/:id/edit',
        builder: (context, state) =>
            ProductFormPage(productId: int.parse(state.pathParameters['id']!)),
      ),
      // ----- Serials -----
      GoRoute(
        path: AppRoutes.serials,
        builder: (context, state) => const SerialsListPage(),
      ),
      // ----- Inventory -----
      GoRoute(
        path: AppRoutes.inventory,
        builder: (context, state) => const InventoryPage(),
      ),
      // ----- Sales -----
      GoRoute(
        path: AppRoutes.sales,
        builder: (context, state) => const SalesPage(),
      ),
      // ----- Installments -----
      GoRoute(
        path: AppRoutes.installments,
        builder: (context, state) => const InstallmentsPage(),
      ),
      // ----- Invoices -----
      GoRoute(
        path: AppRoutes.invoices,
        builder: (context, state) => const InvoicesListPage(),
      ),
      GoRoute(
        path: '/invoices/:id',
        builder: (context, state) => InvoiceDetailsPage(
          invoiceId: int.parse(state.pathParameters['id']!),
        ),
      ),
      // ----- Returns -----
      GoRoute(
        path: AppRoutes.returns,
        builder: (context, state) => const ReturnsListPage(),
      ),
      GoRoute(
        path: '/returns/new',
        builder: (context, state) => const ReturnCreatePage(),
      ),
      GoRoute(
        path: '/returns/:id',
        builder: (context, state) =>
            ReturnDetailsPage(returnId: int.parse(state.pathParameters['id']!)),
      ),
      // ----- Settings -----
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      // ----- Suppliers -----
      GoRoute(
        path: AppRoutes.suppliers,
        builder: (context, state) => const SuppliersListPage(),
      ),
      GoRoute(
        path: '/suppliers/new',
        builder: (context, state) => const SupplierFormPage(),
      ),
      GoRoute(
        path: '/suppliers/:id',
        builder: (context, state) => SupplierDetailsPage(
          supplierId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/suppliers/:id/edit',
        builder: (context, state) => SupplierFormPage(
          supplierId: int.parse(state.pathParameters['id']!),
        ),
      ),
      // ----- Purchases -----
      GoRoute(
        path: AppRoutes.purchases,
        builder: (context, state) => const PurchasesListPage(),
      ),
      GoRoute(
        path: '/purchases/new',
        builder: (context, state) => const PurchaseInvoicePage(),
      ),
      GoRoute(
        path: '/purchases/:id',
        builder: (context, state) => PurchaseInvoicePage(
          purchaseId: int.parse(state.pathParameters['id']!),
        ),
      ),
      // ----- Expenses -----
      GoRoute(
        path: AppRoutes.expenses,
        builder: (context, state) => const ExpensesListPage(),
      ),
      GoRoute(
        path: '/expenses/new',
        builder: (context, state) => const ExpenseFormPage(),
      ),
      GoRoute(
        path: '/expenses/:id/edit',
        builder: (context, state) =>
            ExpenseFormPage(expenseId: int.parse(state.pathParameters['id']!)),
      ),
      // ----- Reports -----
      GoRoute(
        path: AppRoutes.reports,
        builder: (context, state) => const ReportsPage(),
      ),
      // ----- Users -----
      GoRoute(
        path: AppRoutes.users,
        builder: (context, state) => const UsersListPage(),
      ),
      GoRoute(
        path: '/users/new',
        builder: (context, state) => const UserFormPage(),
      ),
      GoRoute(
        path: '/users/:id/edit',
        builder: (context, state) =>
            UserFormPage(userId: int.parse(state.pathParameters['id']!)),
      ),
      // ----- Vaults & Cash -----
      GoRoute(
        path: AppRoutes.vaults,
        builder: (context, state) => const VaultsPage(),
      ),
      // ----- Stocktaking -----
      GoRoute(
        path: AppRoutes.stocktaking,
        builder: (context, state) => const StocktakingPage(),
      ),
      // ----- Audit Trail -----
      GoRoute(
        path: AppRoutes.audit,
        builder: (context, state) => const AuditPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => SettingsPage(
          initialTab: state.uri.queryParameters['tab'],
        ),
      ),
    ],
  );
});
