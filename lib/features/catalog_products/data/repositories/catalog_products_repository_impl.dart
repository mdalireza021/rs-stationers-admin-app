import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/catalog_product.dart';
import '../../domain/repositories/catalog_products_repository.dart';
import '../datasources/catalog_products_remote_data_source.dart';

class CatalogProductsRepositoryImpl implements CatalogProductsRepository {
  CatalogProductsRepositoryImpl(this._remote);
  final CatalogProductsRemoteDataSource _remote;

  @override
  Future<Result<Paged<CatalogProductSummary>>> list(ListParams params) =>
      guard(() => _remote.list(params));

  @override
  Future<Result<CatalogProduct>> get(int id) => guard(() => _remote.get(id));

  @override
  Future<Result<CatalogProduct>> create(
    CatalogProduct product, {
    FirstVariant? variant,
  }) => guard(() => _remote.create(product, variant));

  @override
  Future<Result<CatalogProduct>> update(CatalogProduct product) =>
      guard(() => _remote.update(product));

  @override
  Future<Result<CatalogProduct>> setStatus(int id, ProductStatus status) =>
      guard(() => _remote.setStatus(id, status));

  @override
  Future<Result<void>> delete(int id) => guard(() => _remote.delete(id));

  @override
  Future<Result<List<Specification>>> specifications(int productId) =>
      guard(() => _remote.specifications(productId));

  @override
  Future<Result<List<Specification>>> saveSpecifications(
    int productId,
    List<Specification> specifications,
  ) => guard(() => _remote.saveSpecifications(productId, specifications));

  @override
  Future<Result<List<CatalogImage>>> images(ImageOwner owner) =>
      guard(() => _remote.images(owner));

  @override
  Future<Result<List<CatalogImage>>> saveImage(
    ImageOwner owner,
    CatalogImage image,
  ) => guard(() => _remote.saveImage(owner, image));

  @override
  Future<Result<List<CatalogImage>>> deleteImage(
    ImageOwner owner,
    int imageId,
  ) => guard(() => _remote.deleteImage(owner, imageId));
}
