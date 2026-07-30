import 'package:devixa_erp_system/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// Creates an in-memory [AppDatabase] suitable for unit testing.
AppDatabase createTestDatabase() {
  return AppDatabase.forTesting(NativeDatabase.memory());
}

// Auto-incrementing counters to avoid UNIQUE constraint collisions
// when helpers are called multiple times within the same test file.
int _productCounter = 0;
int _serialCounter = 0;
int _customerCounter = 0;
int _userCounter = 0;
int _expenseCounter = 0;

/// Resets counters — call in setUp to ensure unique codes per test.
void resetTestCounters() {
  _productCounter = 0;
  _serialCounter = 0;
  _customerCounter = 0;
  _userCounter = 0;
  _expenseCounter = 0;
}

/// Inserts a product and returns its ID.
/// Uses auto-incrementing code to avoid UNIQUE constraint violations.
Future<int> insertTestProduct(
  AppDatabase db, {
  String name = 'Test Product',
  String? code,
  double purchasePrice = 100,
  double cashPrice = 200,
  double installmentPrice = 250,
  int warrantyMonths = 12,
  int minStock = 5,
}) async {
  _productCounter++;
  return await db
      .into(db.products)
      .insert(
        ProductsCompanion.insert(
          name: name,
          code: code ?? 'PROD-$_productCounter',
          purchasePrice: Value(purchasePrice),
          cashPrice: Value(cashPrice),
          installmentPrice: Value(installmentPrice),
          warrantyMonths: Value(warrantyMonths),
          minStock: Value(minStock),
        ),
      );
}

/// Inserts a serial and returns its ID.
/// Uses auto-incrementing serial/barcode to avoid UNIQUE constraint violations.
Future<int> insertTestSerial(
  AppDatabase db,
  int productId, {
  String? serialNumber,
  String? barcode,
  String status = 'available',
}) async {
  _serialCounter++;
  return await db
      .into(db.productSerials)
      .insert(
        ProductSerialsCompanion.insert(
          serialNumber: serialNumber ?? 'SN-$_serialCounter',
          barcode: barcode ?? 'BC-$_serialCounter',
          productId: productId,
          status: Value(status),
        ),
      );
}

/// Inserts a customer and returns its ID.
/// Uses auto-incrementing code to avoid UNIQUE constraint violations.
Future<int> insertTestCustomer(
  AppDatabase db, {
  String name = 'Test Customer',
  String? code,
  String phone = '01000000000',
}) async {
  _customerCounter++;
  return await db
      .into(db.customers)
      .insert(
        CustomersCompanion.insert(
          fullName: name,
          code: code ?? 'CUST-$_customerCounter',
          phone: phone,
        ),
      );
}

/// Inserts a user and returns its ID.
/// Uses auto-incrementing username to avoid UNIQUE constraint violations.
Future<int> insertTestUser(
  AppDatabase db, {
  String? username,
  String fullName = 'Test User',
  String passwordHash = 'hash',
}) async {
  _userCounter++;
  return await db
      .into(db.users)
      .insert(
        UsersCompanion.insert(
          username: username ?? 'user-$_userCounter',
          passwordHash: passwordHash,
          fullName: fullName,
        ),
      );
}

/// Inserts an expense category and returns its ID.
Future<int> insertTestExpenseCategory(
  AppDatabase db, {
  String name = 'Test Category',
}) async {
  return await db
      .into(db.expenseCategories)
      .insert(ExpenseCategoriesCompanion.insert(name: name));
}

/// Inserts an expense and returns its ID.
/// Uses auto-incrementing code to avoid UNIQUE constraint violations.
Future<int> insertTestExpense(
  AppDatabase db, {
  required double amount,
  String? code,
  int? categoryId,
  DateTime? date,
}) async {
  _expenseCounter++;
  return await db
      .into(db.expenses)
      .insert(
        ExpensesCompanion.insert(
          code: code ?? 'EXP-$_expenseCounter',
          amount: amount,
          categoryId: Value(categoryId),
          date: Value(date ?? DateTime.now()),
        ),
      );
}
