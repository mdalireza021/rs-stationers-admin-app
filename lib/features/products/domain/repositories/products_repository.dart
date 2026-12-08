import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/product_detail.dart';
import '../entities/product_summary.dart';

abstract class ProductsRepository {
  Future<Result<Paged<ProductSummary>>> getProducts(ListParams params);
  Future<Result<ProductDetail>> getProduct(int id);

  /// Creates the product, or replaces product [id] when given.
  Future<Result<ProductDetail>> saveProduct(int? id, ProductInput input);
  Future<Result<void>> deleteProduct(int id);
  Future<Result<void>> setPublished(int id, bool published);

  /// Sets the stock of a product without combinations.
  Future<Result<void>> setStock(int id, int quantity);
}
