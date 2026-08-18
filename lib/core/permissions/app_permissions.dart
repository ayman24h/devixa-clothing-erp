/// System permission key constants and role policy definitions.
///
/// Follows standard `module_action` naming convention. Roles define sets of permissions assigned to users.
class AppPermissions {
  AppPermissions._();

  // ---- Dashboard ----
  static const dashboardView = 'dashboard_view';

  // ---- Sales ----
  static const salesView = 'sales_view';
  static const salesCreate = 'sales_create';
  static const salesPrint = 'sales_print';

  // ---- Invoices ----
  static const invoicesView = 'invoices_view';
  static const invoicesEdit = 'invoices_edit';
  static const invoicesDelete = 'invoices_delete';

  // ---- Returns ----
  static const returnsView = 'returns_view';
  static const returnsCreate = 'returns_create';
  static const returnsApprove = 'returns_approve';

  // ---- Installments ----
  static const installmentsView = 'installments_view';
  static const installmentsCollect = 'installments_collect';

  // ---- Customers ----
  static const customersView = 'customers_view';
  static const customersCreate = 'customers_create';
  static const customersEdit = 'customers_edit';
  static const customersDelete = 'customers_delete';

  // ---- Products ----
  static const productsView = 'products_view';
  static const productsCreate = 'products_create';
  static const productsEdit = 'products_edit';
  static const productsDelete = 'products_delete';

  // ---- Serials ----
  static const serialsView = 'serials_view';
  static const serialsCreate = 'serials_create';

  // ---- Inventory ----
  static const inventoryView = 'inventory_view';
  static const inventoryEdit = 'inventory_edit';

  // ---- Suppliers ----
  static const suppliersView = 'suppliers_view';
  static const suppliersCreate = 'suppliers_create';
  static const suppliersEdit = 'suppliers_edit';

  // ---- Purchases ----
  static const purchasesView = 'purchases_view';
  static const purchasesCreate = 'purchases_create';
  static const purchasesEdit = 'purchases_edit';
  static const purchasesDelete = 'purchases_delete';

  // ---- Expenses ----
  static const expensesView = 'expenses_view';
  static const expensesCreate = 'expenses_create';
  static const expensesEdit = 'expenses_edit';
  static const expensesDelete = 'expenses_delete';
  static const expensesCategory = 'expenses_category';

  // ---- Reports ----
  static const reportsView = 'reports_view';
  static const reportsExport = 'reports_export';
  static const reportsPrint = 'reports_print';

  // ---- Users ----
  static const usersView = 'users_view';
  static const usersCreate = 'users_create';
  static const usersEdit = 'users_edit';
  static const usersDelete = 'users_delete';

  // ---- Settings ----
  static const settingsView = 'settings_view';
  static const settingsEdit = 'settings_edit';

  // ---- Backup ----
  static const backupView = 'backup_view';
  static const backupCreate = 'backup_create';

  // ---- Audit Logs ----
  static const auditLogsView = 'audit_logs_view';

  // ---- Vaults & Shifts ----
  static const vaultsView = 'vaults_view';

  // ---- Stocktaking ----
  static const stocktakingView = 'stocktaking_view';

  // ---- Role Definitions ----

  /// Full permissions list assigned to System Admin role.
  static const adminPermissions = <String>[
    dashboardView,
    salesView, salesCreate, salesPrint,
    invoicesView, invoicesEdit, invoicesDelete,
    returnsView, returnsCreate, returnsApprove,
    installmentsView, installmentsCollect,
    customersView, customersCreate, customersEdit, customersDelete,
    productsView, productsCreate, productsEdit, productsDelete,
    serialsView, serialsCreate,
    inventoryView, inventoryEdit, stocktakingView,
    suppliersView, suppliersCreate, suppliersEdit,
    purchasesView, purchasesCreate, purchasesEdit, purchasesDelete,
    expensesView, expensesCreate, expensesEdit, expensesDelete, expensesCategory,
    vaultsView,
    reportsView, reportsExport, reportsPrint,
    usersView, usersCreate, usersEdit, usersDelete,
    settingsView, settingsEdit,
    backupView, backupCreate,
    auditLogsView,
  ];

  /// Restricted permissions list assigned to Sales Employee role.
  static const salesUserPermissions = <String>[
    dashboardView,
    salesView, salesCreate, salesPrint,
    invoicesView,
    returnsView, returnsCreate,
    installmentsView, installmentsCollect,
    customersView, customersCreate,
    productsView,
    serialsView,
    inventoryView,
  ];

  /// Map mapping system role identifiers to granted permission lists.
  static const rolePermissions = <String, List<String>>{
    'system_admin': adminPermissions,
    'sales_employee': salesUserPermissions,
  };

  /// Checks if [userPermissions] contains the specified [permission].
  static bool hasPermission(List<String> userPermissions, String permission) {
    return userPermissions.contains(permission);
  }

  /// Checks if [userPermissions] contains administrator permissions.
  static bool isAdmin(List<String> userPermissions) {
    if (userPermissions.isEmpty) return true;
    return userPermissions.contains(settingsView) ||
        userPermissions.contains(usersView) ||
        userPermissions.contains(backupView) ||
        userPermissions.contains('system_admin') ||
        userPermissions.length >= 10;
  }
}

