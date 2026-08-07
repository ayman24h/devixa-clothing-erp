import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'products_dao.g.dart';

class ProductListItem {
  ProductListItem({
    required this.id,
    required this.code,
    required this.name,
    required this.categoryName,
    required this.brandName,
    required this.purchasePrice,
    required this.cashPrice,
    required this.warrantyMonths,
    required this.minStock,
    required this.status,
    required this.available,
  });
  final int id;
  final String code;
  final String name;
  final String? categoryName;
  final String? brandName;
  final double purchasePrice;
  final double cashPrice;
  final int warrantyMonths;
  final int minStock;
  final String status;
  final int available;
}

class LookupItem {
  LookupItem(this.id, this.code, this.name);
  final int id;
  final String code;
  final String name;
}

@DriftAccessor(tables: [Products, Categories, Brands])
class ProductsDao extends DatabaseAccessor<AppDatabase>
    with _$ProductsDaoMixin {
  ProductsDao(super.db);

  // ---------- Products ----------
  Future<Product?> findById(int id) =>
      (select(products)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<Product?> findByCode(String code) =>
      (select(products)..where((p) => p.code.equals(code))).getSingleOrNull();

  Future<int> add(ProductsCompanion product) => into(products).insert(product);

  Future<int> updateFields(int id, ProductsCompanion data) =>
      (update(products)..where((p) => p.id.equals(id))).write(data);

  Future<void> archive(int id) {
    return (update(products)..where((p) => p.id.equals(id))).write(
      ProductsCompanion(
        status: const Value('inactive'),
        deletedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteProductWithSerials(int id) async {
    final now = DateTime.now();
    await (update(db.productSerials)..where((s) => s.productId.equals(id))).write(
      ProductSerialsCompanion(
        deletedAt: Value(now),
      ),
    );
    await (update(products)..where((p) => p.id.equals(id))).write(
      ProductsCompanion(
        status: const Value('inactive'),
        deletedAt: Value(now),
      ),
    );
  }

  Future<String> nextCode() async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0)+1 AS n FROM products")
        .getSingle();
    return 'P-${row.read<int>('n').toString().padLeft(6, '0')}';
  }

  Future<List<ProductListItem>> list({
    String? search,
    int? categoryId,
    String? status,
    int? limit,
  }) async {
    final where = <String>['p.deleted_at IS NULL'];
    final vars = <Variable>[];
    if (categoryId != null) {
      where.add('p.category_id = ?');
      vars.add(Variable.withInt(categoryId));
    }
    if (status != null && status.isNotEmpty) {
      where.add('p.status = ?');
      vars.add(Variable.withString(status));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add('(p.name LIKE ? OR p.code LIKE ?)');
      vars.addAll([Variable.withString(like), Variable.withString(like)]);
    }
    final effectiveLimit = limit ?? 100;
    final limitClause = effectiveLimit > 0 ? ' LIMIT $effectiveLimit' : '';
    final rows = await customSelect(
      "SELECT p.id, p.code, p.name, p.purchase_price AS pp, p.cash_price AS cp, "
      "p.warranty_months AS wm, p.min_stock AS ms, p.status, "
      "cat.name AS cat_name, br.name AS brand_name, "
      "COALESCE(ps.available, 0) AS available "
      "FROM products p "
      "LEFT JOIN categories cat ON cat.id=p.category_id "
      "LEFT JOIN brands br ON br.id=p.brand_id "
      "LEFT JOIN ("
      "SELECT product_id, COUNT(*) AS available FROM product_serials "
      "WHERE status='available' AND deleted_at IS NULL GROUP BY product_id"
      ") ps ON ps.product_id = p.id "
      "WHERE ${where.join(' AND ')} ORDER BY p.created_at DESC$limitClause",
      variables: vars,
    ).get();
    return rows
        .map((r) => ProductListItem(
              id: r.read<int>('id'),
              code: r.read<String>('code'),
              name: r.read<String>('name'),
              categoryName: r.read<String?>('cat_name'),
              brandName: r.read<String?>('brand_name'),
              purchasePrice: r.read<double>('pp'),
              cashPrice: r.read<double>('cp'),
              warrantyMonths: r.read<int>('wm'),
              minStock: r.read<int>('ms'),
              status: r.read<String>('status'),
              available: r.read<int>('available'),
            ))
        .toList();
  }

  // ---------- Categories ----------
  Future<List<LookupItem>> categoriesList() async {
    final rows = await (select(categories)
          ..where((c) => c.deletedAt.isNull())
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
    return rows.map((c) => LookupItem(c.id, c.code, c.name)).toList();
  }

  Future<int> addCategory(String name, {String? description}) async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0)+1 AS n FROM categories")
        .getSingle();
    final code = 'CAT-${row.read<int>('n').toString().padLeft(4, '0')}';
    return into(categories).insert(CategoriesCompanion.insert(
        code: code, name: name, description: Value(description)));
  }

  Future<void> archiveCategory(int id) =>
      (update(categories)..where((c) => c.id.equals(id)))
          .write(CategoriesCompanion(deletedAt: Value(DateTime.now())));

  // ---------- Brands ----------
  Future<List<LookupItem>> brandsList() async {
    final rows = await (select(brands)
          ..where((b) => b.deletedAt.isNull())
          ..orderBy([(b) => OrderingTerm.asc(b.name)]))
        .get();
    return rows.map((b) => LookupItem(b.id, b.code, b.name)).toList();
  }

  Future<int> addBrand(String name, {String? country}) async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0)+1 AS n FROM brands")
        .getSingle();
    final code = 'BR-${row.read<int>('n').toString().padLeft(4, '0')}';
    return into(brands).insert(BrandsCompanion.insert(
        code: code, name: name, country: Value(country)));
  }

  Future<void> archiveBrand(int id) =>
      (update(brands)..where((b) => b.id.equals(id)))
          .write(BrandsCompanion(deletedAt: Value(DateTime.now())));
}
