import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/product_summary.dart';
import '../repositories/products_repository.dart';

class GetProductsUseCase implements UseCase<Paged<ProductSummary>, ListParams> {
  GetProductsUseCase(this._repo);
  final ProductsRepository _repo;

  @override
  Future<Result<Paged<ProductSummary>>> call(ListParams params) =>
      _repo.getProducts(params);
}
