import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'connection/connection.dart';

import '../core/services/first_run_service.dart';
import '../core/constants/db_constants.dart';
import 'daos/customers_dao.dart';
import 'daos/dashboard_dao.dart';
import 'daos/inventory_dao.dart';
import 'daos/installments_dao.dart';
import 'daos/invoices_dao.dart';
import 'daos/print_assignments_dao.dart';
import 'daos/purchases_dao.dart';
import 'daos/print_templates_dao.dart';
import 'daos/printer_profiles_dao.dart';
import 'daos/returns_dao.dart';
import 'daos/reports_dao.dart';
import 'daos/sales_dao.dart';
import 'daos/suppliers_dao.dart';
import 'daos/expenses_dao.dart';
import 'daos/products_dao.dart';
import 'daos/serials_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/users_dao.dart';
import 'daos/vaults_dao.dart';
import 'daos/stocktakes_dao.dart';
import 'daos/audit_dao.dart';
import 'tables/auth_tables.dart';
import 'tables/crm_tables.dart';
import 'tables/finance_tables.dart';
import 'tables/installment_tables.dart';
import 'tables/inventory_tables.dart';
import 'tables/purchase_tables.dart';
import 'tables/sales_tables.dart';
import 'tables/settings_tables.dart';
import 'tables/system_tables.dart';
import 'tables/printer_tables.dart';
import 'tables/print_assignment_tables.dart';

part 'app_database.g.dart';

/// Central Drift (SQLite) database class definition for Devixa ERP.
///
/// Registers all entity tables and DAOs, defines database schema version, handles migration steps between versions,
/// creates performance indexes, and configures native SQLite engine connection pragmas (WAL mode, foreign keys).
@DriftDatabase(
  tables: [
    // Authentication
    Branches, Users, Roles, Permissions, UserRoles, RolePermissions,
    // CRM
    Customers, Suppliers,
    // Inventory
    Categories, Brands, Products, ProductSerials, StockMovements,
    InventoryCounts, Stocktakes, StocktakeItems,
    // Sales
    Invoices, InvoiceItems, Returns, ReturnItems,
    // Purchases
    PurchaseInvoices, PurchaseItems,
    // Installments
    InstallmentContracts, Installments, InstallmentPayments,
    // Finance
    ExpenseCategories, Expenses, CashTransactions, Vaults, Shifts, VaultTransfers,
    // System
    Notifications, AuditLogs, AppSettings, Backups, SystemLogs,
    // Settings
    PrintTemplates, BarcodeTemplates,
    // Printing
    PrinterProfiles, PrintAssignments,
  ],
  daos: [
    UsersDao, CustomersDao, ProductsDao, SerialsDao, DashboardDao,
    InventoryDao, SalesDao, InstallmentsDao, InvoicesDao, SettingsDao,
    PrinterProfilesDao, PrintTemplatesDao, PrintAssignmentsDao,
    ReturnsDao, SuppliersDao, ExpensesDao, ReportsDao, PurchasesDao,
    VaultsDao, StocktakesDao, AuditDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  /// Constructor for testing (in-memory SQLite database executor).
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => DbConstants.schemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
          await _createPrintAssignmentIndexes();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // Add settings tables (print and barcode templates)
            await m.createTable(printTemplates);
            await m.createTable(barcodeTemplates);
          }
          if (from < 3) {
            // Add printer profiles table
            await m.createTable(printerProfiles);
          }
          if (from < 4) {
            // Standardize print templates to 80mm thermal receipt format
            await customStatement(
              "UPDATE print_templates SET paper_size = 'receipt_80' "
              "WHERE paper_size IN ('a4', 'a5')",
            );
          }
          if (from < 5) {
            // Add approval audit fields to returns
            await m.addColumn(returns, returns.approvedBy);
            await m.addColumn(returns, returns.approvedAt);
          }
          if (from < 6) {
            // Add commercial register to app_settings and audit fields to invoices/expenses
            await m.addColumn(appSettings, appSettings.commercialRegister);
            await m.addColumn(invoices, invoices.updatedBy);
            await m.addColumn(invoices, invoices.updatedAt);
            await m.addColumn(expenses, expenses.updatedBy);
            await m.addColumn(expenses, expenses.updatedAt);
          }
          if (from < 7) {
            // Recreate app_settings table to remove default 'My Company' constraint
            await customStatement(
              "CREATE TABLE app_settings_new ("
              "id INTEGER PRIMARY KEY AUTOINCREMENT, "
              "company_name TEXT, "
              "logo TEXT, "
              "phone TEXT, "
              "address TEXT, "
              "currency TEXT NOT NULL DEFAULT 'EGP', "
              "theme TEXT NOT NULL DEFAULT 'light', "
              "backup_path TEXT, "
              "auto_backup INTEGER NOT NULL DEFAULT 0, "
              "language TEXT NOT NULL DEFAULT 'ar', "
              "commercial_register TEXT)",
            );
            await customStatement(
              "INSERT INTO app_settings_new "
              "(id, company_name, logo, phone, address, currency, theme, "
              "backup_path, auto_backup, language, commercial_register) "
              "SELECT id, company_name, logo, phone, address, currency, theme, "
              "backup_path, auto_backup, language, commercial_register "
              "FROM app_settings",
            );
            await customStatement("DROP TABLE app_settings");
            await customStatement(
              "ALTER TABLE app_settings_new RENAME TO app_settings",
            );
          }
          if (from < 8) {
            // Add print assignments table and standardize document type keys
            await m.createTable(printAssignments);
            await _createPrintAssignmentIndexes();

            await customStatement(
              "UPDATE print_templates SET document_type = 'sales_invoice' "
              "WHERE document_type = 'invoice'",
            );
            await customStatement(
              "UPDATE print_templates SET document_type = 'customer_statement' "
              "WHERE document_type = 'statement'",
            );

            await customStatement(
              "INSERT INTO print_assignments (document_type, print_template_id) "
              "SELECT document_type, id FROM print_templates "
              "WHERE is_default = 1 AND is_active = 1",
            );
          }
          if (from < 9) {
            await m.createTable(purchaseInvoices);
            await m.createTable(purchaseItems);
            await m.addColumn(products, products.supplierId);
          }
          if (from < 10) {
            await _ensurePurchasesSchema();
          }
          if (from < 11) {
            await m.createTable(vaults);
            await m.createTable(shifts);
            await m.createTable(vaultTransfers);
            await m.createTable(stocktakes);
            await m.createTable(stocktakeItems);
            await m.addColumn(cashTransactions, cashTransactions.vaultId);
            await _ensureNewTablesSchema();
          }
        },
        beforeOpen: (details) async {
          // Enable foreign keys, WAL journal mode, and performance pragmas in SQLite
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
          await customStatement('PRAGMA synchronous = NORMAL');
          await customStatement('PRAGMA cache_size = -64000');
          await _ensurePurchasesSchema();
          await _ensureNewTablesSchema();
          await _createIndexes();
          await _createPrintAssignmentIndexes();
        },
      );

  /// Ensures vaults, shifts, transfers, stocktakes, and audit tables exist across versions
  Future<void> _ensureNewTablesSchema() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS vaults (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'cash_drawer',
        account_number TEXT,
        balance REAL NOT NULL DEFAULT 0,
        is_default INTEGER NOT NULL DEFAULT 0,
        branch_id INTEGER REFERENCES branches (id),
        status TEXT NOT NULL DEFAULT 'active',
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
        updated_at INTEGER,
        deleted_at INTEGER
      )
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS shifts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        shift_number TEXT NOT NULL,
        user_id INTEGER REFERENCES users (id),
        vault_id INTEGER REFERENCES vaults (id),
        start_time INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
        end_time INTEGER,
        starting_cash REAL NOT NULL DEFAULT 0,
        total_sales_cash REAL NOT NULL DEFAULT 0,
        total_expenses_cash REAL NOT NULL DEFAULT 0,
        expected_cash REAL NOT NULL DEFAULT 0,
        actual_cash REAL,
        difference REAL,
        status TEXT NOT NULL DEFAULT 'open',
        notes TEXT,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
      )
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS vault_transfers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        from_vault_id INTEGER NOT NULL REFERENCES vaults (id),
        to_vault_id INTEGER NOT NULL REFERENCES vaults (id),
        amount REAL NOT NULL,
        date INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
        user_id INTEGER REFERENCES users (id),
        notes TEXT,
        status TEXT NOT NULL DEFAULT 'completed',
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
      )
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS stocktakes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL,
        date INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
        branch_id INTEGER REFERENCES branches (id),
        status TEXT NOT NULL DEFAULT 'draft',
        total_expected_qty INTEGER NOT NULL DEFAULT 0,
        total_actual_qty INTEGER NOT NULL DEFAULT 0,
        total_difference_qty INTEGER NOT NULL DEFAULT 0,
        total_difference_value REAL NOT NULL DEFAULT 0,
        created_by_id INTEGER REFERENCES users (id),
        notes TEXT,
        completed_at INTEGER,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
      )
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS stocktake_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        stocktake_id INTEGER NOT NULL REFERENCES stocktakes (id),
        product_id INTEGER NOT NULL REFERENCES products (id),
        expected_qty INTEGER NOT NULL DEFAULT 0,
        actual_qty INTEGER NOT NULL DEFAULT 0,
        difference_qty INTEGER NOT NULL DEFAULT 0,
        cost_price REAL NOT NULL DEFAULT 0,
        difference_value REAL NOT NULL DEFAULT 0
      )
    ''');

    // Ensure default vault exists
    final vaultRows = await customSelect(
      "SELECT id FROM vaults WHERE deleted_at IS NULL LIMIT 1",
    ).get();

    if (vaultRows.isEmpty) {
      await customStatement('''
        INSERT INTO vaults (name, type, balance, is_default, status, created_at)
        VALUES ('درج الكاشير الرئيسي', 'cash_drawer', 0, 1, 'active', strftime('%s', 'now'))
      ''');
    }
  }

  /// Ensures purchase tables and any missing columns exist across versions
  Future<void> _ensurePurchasesSchema() async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='purchase_invoices'",
    ).get();

    if (tables.isEmpty) {
      await customStatement('''
        CREATE TABLE IF NOT EXISTS purchase_invoices (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          invoice_number TEXT NOT NULL UNIQUE,
          invoice_date INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
          supplier_id INTEGER REFERENCES suppliers (id),
          branch_id INTEGER REFERENCES branches (id),
          employee_id INTEGER REFERENCES users (id),
          payment_method TEXT NOT NULL DEFAULT 'cash',
          subtotal REAL NOT NULL DEFAULT 0,
          discount REAL NOT NULL DEFAULT 0,
          total REAL NOT NULL DEFAULT 0,
          paid REAL NOT NULL DEFAULT 0,
          remaining REAL NOT NULL DEFAULT 0,
          notes TEXT,
          status TEXT NOT NULL DEFAULT 'active',
          created_by INTEGER REFERENCES users (id),
          updated_by INTEGER REFERENCES users (id),
          created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
          updated_at INTEGER,
          deleted_at INTEGER
        )
      ''');
    } else {
      await _ensureColumnExists('purchase_invoices', 'payment_method', "TEXT NOT NULL DEFAULT 'cash'");
      await _ensureColumnExists('purchase_invoices', 'branch_id', 'INTEGER');
      await _ensureColumnExists('purchase_invoices', 'employee_id', 'INTEGER');
      await _ensureColumnExists('purchase_invoices', 'subtotal', 'REAL NOT NULL DEFAULT 0');
      await _ensureColumnExists('purchase_invoices', 'discount', 'REAL NOT NULL DEFAULT 0');
      await _ensureColumnExists('purchase_invoices', 'total', 'REAL NOT NULL DEFAULT 0');
      await _ensureColumnExists('purchase_invoices', 'paid', 'REAL NOT NULL DEFAULT 0');
      await _ensureColumnExists('purchase_invoices', 'remaining', 'REAL NOT NULL DEFAULT 0');
      await _ensureColumnExists('purchase_invoices', 'notes', 'TEXT');
      await _ensureColumnExists('purchase_invoices', 'status', "TEXT NOT NULL DEFAULT 'active'");
      await _ensureColumnExists('purchase_invoices', 'created_by', 'INTEGER');
      await _ensureColumnExists('purchase_invoices', 'updated_by', 'INTEGER');
      await _ensureColumnExists('purchase_invoices', 'created_at', "INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))");
      await _ensureColumnExists('purchase_invoices', 'updated_at', 'INTEGER');
      await _ensureColumnExists('purchase_invoices', 'deleted_at', 'INTEGER');
    }

    final itemTables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='purchase_items'",
    ).get();
    if (itemTables.isEmpty) {
      await customStatement('''
        CREATE TABLE IF NOT EXISTS purchase_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          purchase_id INTEGER NOT NULL REFERENCES purchase_invoices (id),
          product_id INTEGER NOT NULL REFERENCES products (id),
          quantity INTEGER NOT NULL DEFAULT 1,
          purchase_price REAL NOT NULL DEFAULT 0,
          total REAL NOT NULL DEFAULT 0
        )
      ''');
    }

    await _ensureColumnExists('products', 'supplier_id', 'INTEGER');
  }

  /// Helper to safely add column if it does not already exist
  Future<void> _ensureColumnExists(String tableName, String columnName, String columnDefinition) async {
    try {
      final info = await customSelect('PRAGMA table_info("$tableName")').get();
      final hasColumn = info.any((row) => row.read<String>('name') == columnName);
      if (!hasColumn) {
        await customStatement('ALTER TABLE "$tableName" ADD COLUMN $columnName $columnDefinition;');
      }
    } catch (_) {
      // Ignored if table doesn't exist yet or column addition is unsupported
    }
  }

  /// Creates indexes on frequently queried, filtered, and sorted table columns for query optimization.
  Future<void> _createIndexes() async {
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_customers_phone ON customers(phone)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_customers_national ON customers(national_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_serials_serial ON product_serials(serial_number)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_serials_barcode ON product_serials(barcode)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_serials_status ON product_serials(status)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_serials_product_id ON product_serials(product_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_serials_product_status ON product_serials(product_id, status)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_invoices_number ON invoices(invoice_number)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_invoices_customer ON invoices(customer_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_invoices_date ON invoices(invoice_date)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_invoices_status ON invoices(status)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_invoice_items_invoice ON invoice_items(invoice_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_invoice_items_product ON invoice_items(product_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_purchases_number ON purchase_invoices(invoice_number)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_purchases_supplier ON purchase_invoices(supplier_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_purchases_date ON purchase_invoices(invoice_date)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_purchases_status ON purchase_invoices(status)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_purchase_items_purchase ON purchase_items(purchase_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_purchase_items_product ON purchase_items(product_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_installments_due ON installments(due_date)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_installments_contract ON installments(contract_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_installments_status ON installments(status)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_installment_contracts_customer ON installment_contracts(customer_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(date)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_products_category ON products(category_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_products_brand ON products(brand_id)');
  }

  /// Creates indexes on print assignments table for document type lookup optimization.
  Future<void> _createPrintAssignmentIndexes() async {
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_print_assignment_global '
      'ON print_assignments(document_type) '
      'WHERE branch_id IS NULL AND user_id IS NULL',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_print_assignment_lookup '
      'ON print_assignments(document_type, branch_id, user_id)',
    );
  }

  /// Resolves the absolute file path for the SQLite database file.
  Future<String> get databaseFilePath async {
    if (kIsWeb) return DbConstants.databaseName;
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, DbConstants.databaseName);
  }

  /// Full factory reset: truncates all database tables and resets first-run status.
  Future<void> resetAllData() async {
    await customStatement('PRAGMA foreign_keys = OFF;');
    try {
      for (final table in allTables) {
        await customStatement('DELETE FROM "${table.actualTableName}";');
      }
    } finally {
      await customStatement('PRAGMA foreign_keys = ON;');
    }
    await FirstRunService.resetFirstRun();
  }
}



