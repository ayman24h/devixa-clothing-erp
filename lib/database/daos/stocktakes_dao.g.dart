// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stocktakes_dao.dart';

// ignore_for_file: type=lint
mixin _$StocktakesDaoMixin on DatabaseAccessor<AppDatabase> {
  $BranchesTable get branches => attachedDatabase.branches;
  $UsersTable get users => attachedDatabase.users;
  $StocktakesTable get stocktakes => attachedDatabase.stocktakes;
  $CategoriesTable get categories => attachedDatabase.categories;
  $BrandsTable get brands => attachedDatabase.brands;
  $SuppliersTable get suppliers => attachedDatabase.suppliers;
  $ProductsTable get products => attachedDatabase.products;
  $StocktakeItemsTable get stocktakeItems => attachedDatabase.stocktakeItems;
  $ProductSerialsTable get productSerials => attachedDatabase.productSerials;
  $StockMovementsTable get stockMovements => attachedDatabase.stockMovements;
  StocktakesDaoManager get managers => StocktakesDaoManager(this);
}

class StocktakesDaoManager {
  final _$StocktakesDaoMixin _db;
  StocktakesDaoManager(this._db);
  $$BranchesTableTableManager get branches =>
      $$BranchesTableTableManager(_db.attachedDatabase, _db.branches);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$StocktakesTableTableManager get stocktakes =>
      $$StocktakesTableTableManager(_db.attachedDatabase, _db.stocktakes);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$BrandsTableTableManager get brands =>
      $$BrandsTableTableManager(_db.attachedDatabase, _db.brands);
  $$SuppliersTableTableManager get suppliers =>
      $$SuppliersTableTableManager(_db.attachedDatabase, _db.suppliers);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db.attachedDatabase, _db.products);
  $$StocktakeItemsTableTableManager get stocktakeItems =>
      $$StocktakeItemsTableTableManager(
        _db.attachedDatabase,
        _db.stocktakeItems,
      );
  $$ProductSerialsTableTableManager get productSerials =>
      $$ProductSerialsTableTableManager(
        _db.attachedDatabase,
        _db.productSerials,
      );
  $$StockMovementsTableTableManager get stockMovements =>
      $$StockMovementsTableTableManager(
        _db.attachedDatabase,
        _db.stockMovements,
      );
}
