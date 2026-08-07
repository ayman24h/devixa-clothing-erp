import '../../../../core/utils/result.dart';
import '../entities/product.dart';

abstract class ProductsRepository {
  Future<Result<List<ProductListEntry>>> getProducts(
      {String? search, int? categoryId, String? status, int? limit});
  Future<Result<Product>> getProduct(int id);
  Future<String> nextCode();
  Future<Result<int>> addProduct(Product draft);
  Future<Result<bool>> updateProduct(Product product);
  Future<Result<bool>> archiveProduct(int id);
  Future<Result<bool>> deleteProductWithSerials(int id);

  Future<List<Lookup>> getCategories();
  Future<int> addCategory(String name, {String? description});
  Future<void> archiveCategory(int id);

  Future<List<Lookup>> getBrands();
  Future<int> addBrand(String name, {String? country});
  Future<void> archiveBrand(int id);
}
