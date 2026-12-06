import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/product_summary.dart';

abstract class ProductsRepository {
  Future<Result<Paged<ProductSummary>>> getProducts(ListParams params);
}
