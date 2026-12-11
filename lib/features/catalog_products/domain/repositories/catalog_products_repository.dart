import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/catalog_product.dart';

abstract class CatalogProductsRepository {
  Future<Result<Paged<CatalogProductSummary>>> list(ListParams params);
  Future<Result<CatalogProduct>> get(int id);

  /// [variant] is for a new simple product.
  Future<Result<CatalogProduct>> create(
    CatalogProduct product, {
    FirstVariant? variant,
  });

  /// Replaces the product; its status does not change.
  Future<Result<CatalogProduct>> update(CatalogProduct product);
  Future<Result<CatalogProduct>> setStatus(int id, ProductStatus status);
  Future<Result<void>> delete(int id);

  Future<Result<List<Specification>>> specifications(int productId);
  Future<Result<List<Specification>>> saveSpecifications(
    int productId,
    List<Specification> specifications,
  );

  Future<Result<List<CatalogImage>>> images(ImageOwner owner);

  /// Adds the image, or replaces it when it has an id.
  Future<Result<List<CatalogImage>>> saveImage(
    ImageOwner owner,
    CatalogImage image,
  );
  Future<Result<List<CatalogImage>>> deleteImage(ImageOwner owner, int imageId);
}
