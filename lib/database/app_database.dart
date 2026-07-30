import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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

@DriftDatabase(
  tables: [
    // Authentication
    Branches, Users, Roles, Permissions, UserRoles, RolePermissions,
    // CRM
    Customers, Suppliers,
    // Inventory
    Categories, Brands, Products, ProductSerials, StockMovements,
    InventoryCounts,
    // Sales
    Invoices, InvoiceItems, Returns, ReturnItems,
    // Purchases
    PurchaseInvoices, PurchaseItems,
    // Installments
    InstallmentContracts, Installments, InstallmentPayments,
    // Finance
    ExpenseCategories, Expenses, CashTransactions,
    // System
    Notifications, AuditLogs, AppSettings, Backups, SystemLogs,
    // Settings
    PrintTemplates, BarcodeTemplates,
    // Printing
    PrinterProfiles, PrintAssignments,
  ],
  daos: [UsersDao, CustomersDao, ProductsDao, SerialsDao, DashboardDao,
        InventoryDao, SalesDao, InstallmentsDao, InvoicesDao, SettingsDao,
        PrinterProfilesDao, PrintTemplatesDao, PrintAssignmentsDao,
        ReturnsDao, SuppliersDao, ExpensesDao, ReportsDao, PurchasesDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// مُنشئ للاختبارات (قاعدة بيانات في الذاكرة).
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
            // إضافة جداول الإعدادات (قوالب الطباعة والباركود)
            await m.createTable(printTemplates);
            await m.createTable(barcodeTemplates);
          }
          if (from < 3) {
            // إضافة جدول ملفات تعريف الطابعات
            await m.createTable(printerProfiles);
          }
          if (from < 4) {
            // توحيد قوالب الطباعة على إيصال حراري 80mm (8 سم)
            await customStatement(
              "UPDATE print_templates SET paper_size = 'receipt_80' "
              "WHERE paper_size IN ('a4', 'a5')",
            );
          }
          if (from < 5) {
            // إضافة حقول الموافقة على المرتجعات
            await m.addColumn(returns, returns.approvedBy);
            await m.addColumn(returns, returns.approvedAt);
          }
          if (from < 6) {
            // إضافة السجل التجاري للإعدادات + حقول التدقيق للفواتير والمصروفات
            await m.addColumn(appSettings, appSettings.commercialRegister);
            await m.addColumn(invoices, invoices.updatedBy);
            await m.addColumn(invoices, invoices.updatedAt);
            await m.addColumn(expenses, expenses.updatedBy);
            await m.addColumn(expenses, expenses.updatedAt);
          }
          if (from < 7) {
            // إزالة القيمة الافتراضية 'شركتي' من companyName — أصبحت nullable
            // SQLite لا يدعم ALTER COLUMN، نعيد إنشاء الجدول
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
            // ---- نظام إدارة الطباعة: جدول إسنادات الطباعة + توحيد الأنواع ----
            // إضافة الجدول الجديد فقط — لا يُعدَّل أو يُحذف أي جدول قائم، لذا
            // تُحفظ بيانات المستخدم بالكامل.
            await m.createTable(printAssignments);
            await _createPrintAssignmentIndexes();

            // توحيد رموز نوع المستند في قوالب الطباعة لتطابق طبقة الطباعة
            // (invoice ⇒ sales_invoice، statement ⇒ customer_statement).
            await customStatement(
              "UPDATE print_templates SET document_type = 'sales_invoice' "
              "WHERE document_type = 'invoice'",
            );
            await customStatement(
              "UPDATE print_templates SET document_type = 'customer_statement' "
              "WHERE document_type = 'statement'",
            );

            // إنشاء إسناد عام افتراضي لكل نوع مستند من القالب الافتراضي الحالي.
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
        },
        beforeOpen: (details) async {
          // تفعيل قيود المفاتيح الأجنبية في SQLite.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// فهارس على الحقول القابلة للبحث (حسب وثيقة قاعدة البيانات).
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
        'CREATE INDEX IF NOT EXISTS idx_invoices_number ON invoices(invoice_number)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_installments_due ON installments(due_date)');
  }

  /// فهارس جدول إسنادات الطباعة.
  ///
  /// فهرس فريد جزئي يضمن إسنادًا عامًّا واحدًا لكل نوع مستند (branch/user = NULL)،
  /// مع السماح مستقبلًا بصفوف مخصّصة لكل فرع/مستخدم دون أي كسر للمخطط.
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

  /// مسار ملف قاعدة البيانات (يُستخدم في النسخ الاحتياطي).
  Future<String> get databaseFilePath async {
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, DbConstants.databaseName);
  }

  /// إعادة ضبط المصنع بالكامل: تفريغ كافة الجداول وإعادة تعيين علامة التشغيل الأول.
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

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, DbConstants.databaseName));
    return NativeDatabase.createInBackground(file);
  });
}
