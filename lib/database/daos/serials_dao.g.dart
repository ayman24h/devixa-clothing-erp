// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'serials_dao.dart';

// ignore_for_file: type=lint
mixin _$SerialsDaoMixin on DatabaseAccessor<AppDatabase> {
  $CategoriesTable get categories => attachedDatabase.categories;
  $BrandsTable get brands => attachedDatabase.brands;
  $BranchesTable get branches => attachedDatabase.branches;
  $SuppliersTable get suppliers => attachedDatabase.suppliers;
  $ProductsTable get products => attachedDatabase.products;
  $ProductSerialsTable get productSerials => attachedDatabase.productSerials;
  SerialsDaoManager get managers => SerialsDaoManager(this);
}

class SerialsDaoManager {
  final _$SerialsDaoMixin _db;
  SerialsDaoManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$BrandsTableTableManager get brands =>
      $$BrandsTableTableManager(_db.attachedDatabase, _db.brands);
  $$BranchesTableTableManager get branches =>
      $$BranchesTableTableManager(_db.attachedDatabase, _db.branches);
  $$SuppliersTableTableManager get suppliers =>
      $$SuppliersTableTableManager(_db.attachedDatabase, _db.suppliers);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db.attachedDatabase, _db.products);
  $$ProductSerialsTableTableManager get productSerials =>
      $$ProductSerialsTableTableManager(
        _db.attachedDatabase,
        _db.productSerials,
      );
}
