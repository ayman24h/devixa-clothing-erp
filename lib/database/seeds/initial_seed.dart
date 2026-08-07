import 'package:drift/drift.dart';

import '../app_database.dart';

/// Initial seed population: system roles, permissions, main branch, and print templates.
/// Admin user creation and initial app settings are deferred to the first-run setup wizard.
class InitialSeed {
  InitialSeed(this._db);
  final AppDatabase _db;

  Future<void> run() async {
    // 1) Main branch seed (if missing)
    final existingBranches = await _db.select(_db.branches).get();
    if (existingBranches.isEmpty) {
      await _db.into(_db.branches).insert(
            BranchesCompanion.insert(
              code: 'MAIN',
              name: 'الفرع الرئيسي',
              status: const Value('active'),
            ),
          );
    }

    // 2) System roles & permissions seed (if missing)
    final existingRoles = await _db.select(_db.roles).get();
    if (existingRoles.isEmpty) {
      await _seedRolesAndPermissions();
    }

    // 3) Default print templates seed (if missing)
    final existingTemplates = await _db.select(_db.printTemplates).get();
    if (existingTemplates.isEmpty) {
      await _seedPrintTemplates();
    }

    // 4) Default print assignments seed (if missing) - maps document types to default templates.
    final existingAssignments = await _db.select(_db.printAssignments).get();
    if (existingAssignments.isEmpty) {
      await _seedPrintAssignments();
    }
  }

  Future<void> _seedRolesAndPermissions() async {
    // Role definitions
    final roleDefs = <String, String>{
      'system_admin': 'مدير النظام',
      'branch_manager': 'مدير الفرع',
      'sales_employee': 'موظف المبيعات',
      'warehouse_employee': 'أمين المخزن',
      'accountant': 'المحاسب',
    };
    final roleIds = <String, int>{};
    for (final entry in roleDefs.entries) {
      roleIds[entry.key] = await _db.into(_db.roles).insert(
            RolesCompanion.insert(
              name: entry.value,
              description: Value(entry.key),
            ),
          );
    }

    // Module permission actions
    const modules = [
      'dashboard', 'customers', 'suppliers', 'products', 'categories',
      'serials', 'inventory', 'sales', 'purchases', 'installments', 'returns',
      'expenses', 'reports', 'users', 'settings', 'backup', 'audit_logs',
    ];
    const actions = ['view', 'create', 'edit', 'delete', 'approve'];

    // Populate permission table entries
    final permMap = <String, int>{};
    for (final module in modules) {
      for (final action in actions) {
        final permName = '${module}_$action';
        final permId = await _db.into(_db.permissions).insert(
              PermissionsCompanion.insert(
                permissionName: permName,
                module: module,
              ),
            );
        permMap[permName] = permId;
      }
    }

    // Grant all permissions to system administrator role
    final adminRoleId = roleIds['system_admin']!;
    for (final permId in permMap.values) {
      await _db.into(_db.rolePermissions).insert(
            RolePermissionsCompanion.insert(
              roleId: adminRoleId,
              permissionId: permId,
            ),
          );
    }

    // Grant sales permissions to sales employee role
    final salesRoleId = roleIds['sales_employee']!;
    const salesPerms = [
      'dashboard_view',
      'sales_view', 'sales_create',
      'invoices_view',
      'returns_view', 'returns_create',
      'installments_view',
      'customers_view', 'customers_create',
      'products_view',
      'serials_view',
      'inventory_view',
    ];
    for (final permName in salesPerms) {
      final permId = permMap[permName];
      if (permId != null) {
        await _db.into(_db.rolePermissions).insert(
              RolePermissionsCompanion.insert(
                roleId: salesRoleId,
                permissionId: permId,
              ),
            );
      }
    }
  }

  Future<void> _seedPrintTemplates() async {
    final receipt80Id = await _db.into(_db.printTemplates).insert(
          PrintTemplatesCompanion.insert(
            name: 'إتصال حراري 80mm',
            templateKey: 'receipt_80',
            documentType: 'sales_invoice',
            paperSize: const Value('receipt_80'),
            isDefault: const Value(true),
          ),
        );
    await _db.into(_db.printTemplates).insert(
          PrintTemplatesCompanion.insert(
            name: 'إتصال تحصيل قسط 80mm',
            templateKey: 'receipt_80_installment',
            documentType: 'installment_receipt',
            paperSize: const Value('receipt_80'),
            isDefault: const Value(true),
          ),
        );
    await _db.into(_db.printTemplates).insert(
          PrintTemplatesCompanion.insert(
            name: 'كشف حساب 80mm',
            templateKey: 'receipt_80_statement',
            documentType: 'customer_statement',
            paperSize: const Value('receipt_80'),
            isDefault: const Value(true),
          ),
        );
    await _db.into(_db.printTemplates).insert(
          PrintTemplatesCompanion.insert(
            name: 'ملصق باركود 50×40mm',
            templateKey: 'barcode_50x40',
            documentType: 'barcode_label',
            paperSize: const Value('label_50x40'),
            isDefault: const Value(true),
          ),
        );
    await _db.into(_db.barcodeTemplates).insert(
          BarcodeTemplatesCompanion.insert(
            printTemplateId: receipt80Id,
            name: 'ملصق باركود 50×40mm',
            width: 50.0,
            height: 40.0,
            barcodeType: const Value('code128'),
          ),
        );
  }

  /// Seeds default print assignments mapping each document type to its default print template.
  Future<void> _seedPrintAssignments() async {
    const documentTypes = <String>[
      'sales_invoice',
      'installment_receipt',
      'customer_statement',
      'barcode_label',
    ];

    for (final docType in documentTypes) {
      final template =
          await (_db.select(_db.printTemplates)
                ..where(
                  (t) =>
                      t.documentType.equals(docType) &
                      t.isDefault.equals(true) &
                      t.isActive.equals(true),
                )
                ..limit(1))
              .getSingleOrNull();

      await _db.into(_db.printAssignments).insert(
            PrintAssignmentsCompanion.insert(
              documentType: docType,
              printTemplateId: Value(template?.id),
            ),
          );
    }
  }
}

