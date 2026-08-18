import 'package:drift/drift.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/product.dart';
import '../../domain/repositories/products_repository.dart';
import '../../../../database/daos/products_dao.dart' as db;

class ProductsRepositoryImpl implements ProductsRepository {
  ProductsRepositoryImpl(this._db);
  final db.AppDatabase _db;

  db.ProductsDao get _dao => _db.productsDao;

  @override
  Future<Result<List<ProductListEntry>>> getProducts({
    String? search,
    int? categoryId,
    String? status,
    int? limit,
  }) async {
    try {
      final rows = await _dao.list(
        search: search,
        categoryId: categoryId,
        status: status,
        limit: limit,
      );
      return Success(
        rows
            .map(
              (r) => ProductListEntry(
                id: r.id,
                code: r.code,
                name: r.name,
                categoryName: r.categoryName,
                brandName: r.brandName,
                purchasePrice: r.purchasePrice,
                cashPrice: r.cashPrice,
                warrantyMonths: r.warrantyMonths,
                minStock: r.minStock,
                status: r.status,
                available: r.available,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل المنتجات: $e'));
    }
  }

  @override
  Future<Result<Product>> getProduct(int id) async {
    try {
      final p = await _dao.findById(id);
      if (p == null) return const Error(NotFoundFailure('المنتج غير موجود'));
      return Success(
        Product(
          id: p.id,
          code: p.code,
          name: p.name,
          categoryId: p.categoryId,
          brandId: p.brandId,
          supplierId: p.supplierId,
          purchasePrice: p.purchasePrice,
          cashPrice: p.cashPrice,
          warrantyMonths: p.warrantyMonths,
          minStock: p.minStock,
          description: p.description,
          status: p.status,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل المنتج: $e'));
    }
  }

  @override
  Future<String> nextCode() => _dao.nextCode();

  @override
  Future<Result<int>> addProduct(Product d) async {
    try {
      if (d.name.trim().isEmpty) {
        return const Error(ValidationFailure('اسم المنتج مطلوب'));
      }
      final code = d.code.isNotEmpty ? d.code : await _dao.nextCode();
      final id = await _dao.add(
        db.ProductsCompanion.insert(
          code: code,
          name: d.name.trim(),
          categoryId: Value(d.categoryId),
          brandId: Value(d.brandId),
          supplierId: Value(d.supplierId),
          purchasePrice: Value(d.purchasePrice),
          cashPrice: Value(d.cashPrice),
          warrantyMonths: Value(d.warrantyMonths),
          minStock: Value(d.minStock),
          description: Value(d.description),
          status: Value(d.status),
        ),
      );

      AuditService.log(
        action: 'إضافة منتج جديد (${d.name.trim()})',
        module: 'المنتجات',
        affectedRecord: 'Product #$id ($code)',
        newValue: 'سعر البيع: ${d.cashPrice} ج.م | سعر الشراء: ${d.purchasePrice} ج.م',
      );

      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('فشل حفظ المنتج: $e'));
    }
  }

  @override
  Future<Result<bool>> updateProduct(Product d) async {
    try {
      if (d.id == null) {
        return const Error(ValidationFailure('معرّف المنتج مفقود'));
      }
      await _dao.updateFields(
        d.id!,
        db.ProductsCompanion(
          name: Value(d.name.trim()),
          categoryId: Value(d.categoryId),
          brandId: Value(d.brandId),
          supplierId: Value(d.supplierId),
          purchasePrice: Value(d.purchasePrice),
          cashPrice: Value(d.cashPrice),
          warrantyMonths: Value(d.warrantyMonths),
          minStock: Value(d.minStock),
          description: Value(d.description),
          status: Value(d.status),
          updatedAt: Value(DateTime.now()),
        ),
      );

      AuditService.log(
        action: 'تعديل بيانات المنتج (${d.name.trim()})',
        module: 'المنتجات',
        affectedRecord: 'Product #${d.id}',
        newValue: 'سعر البيع: ${d.cashPrice} ج.م | الحالة: ${d.status}',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل تعديل المنتج: $e'));
    }
  }

  @override
  Future<Result<bool>> archiveProduct(int id) async {
    try {
      await _dao.archive(id);

      AuditService.log(
        action: 'أرشفة منتج #$id',
        module: 'المنتجات',
        affectedRecord: 'Product #$id',
        newValue: 'تمت الأرشفة',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل أرشفة المنتج: $e'));
    }
  }

  @override
  Future<Result<bool>> deleteProductWithSerials(int id) async {
    try {
      await _dao.deleteProductWithSerials(id);

      AuditService.log(
        action: 'حذف منتج بالسيريالات #$id',
        module: 'المنتجات',
        affectedRecord: 'Product #$id',
        newValue: 'تم الحذف النهائي',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل حذف المنتج بالسيريالات: $e'));
    }
  }

  @override
  Future<List<Lookup>> getCategories() async {
    final rows = await _dao.categoriesList();
    return rows.map((r) => Lookup(r.id, r.code, r.name)).toList();
  }

  @override
  Future<int> addCategory(String name, {String? description}) =>
      _dao.addCategory(name, description: description);

  @override
  Future<void> archiveCategory(int id) => _dao.archiveCategory(id);

  @override
  Future<List<Lookup>> getBrands() async {
    final rows = await _dao.brandsList();
    return rows.map((r) => Lookup(r.id, r.code, r.name)).toList();
  }

  @override
  Future<int> addBrand(String name, {String? country}) =>
      _dao.addBrand(name, country: country);

  @override
  Future<void> archiveBrand(int id) => _dao.archiveBrand(id);
}
