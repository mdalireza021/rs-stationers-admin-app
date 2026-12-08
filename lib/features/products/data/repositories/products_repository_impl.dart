import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/product_detail.dart';
import '../../domain/entities/product_summary.dart';
import '../../domain/repositories/products_repository.dart';
import '../datasources/products_remote_data_source.dart';

class ProductsRepositoryImpl implements ProductsRepository {
  ProductsRepositoryImpl(this._remote);
  final ProductsRemoteDataSource _remote;

  @override
  Future<Result<Paged<ProductSummary>>> getProducts(ListParams params) =>
      guard(() => _remote.getProducts(params));

  @override
  Future<Result<ProductDetail>> getProduct(int id) =>
      guard(() => _remote.getProduct(id));

  @override
  Future<Result<ProductDetail>> saveProduct(int? id, ProductInput input) =>
      guard(() => _remote.saveProduct(id, input));

  @override
  Future<Result<void>> deleteProduct(int id) =>
      guard(() => _remote.deleteProduct(id));

  @override
  Future<Result<void>> setPublished(int id, bool published) =>
      guard(() => _remote.setPublished(id, published));

  @override
  Future<Result<void>> setStock(int id, int quantity) =>
      guard(() => _remote.setStock(id, quantity));
}
