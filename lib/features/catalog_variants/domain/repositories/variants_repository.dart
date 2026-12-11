import '../../../../core/result.dart';
import '../entities/variant.dart';

abstract class VariantsRepository {
  Future<Result<List<Variant>>> list(int productId);
  Future<Result<Variant>> get(int productId, int variantId);

  /// Creates it, or replaces it when it has an id.
  Future<Result<Variant>> save(int productId, Variant variant);
  Future<Result<void>> delete(int productId, int variantId);

  Future<Result<List<VariantAxis>>> axes(int productId);
  Future<Result<List<VariantAxis>>> saveAxes(
    int productId,
    List<VariantAxis> axes,
  );

  /// Nothing is saved. [axes] maps an attribute to its chosen options.
  Future<Result<List<Combination>>> preview(
    int productId,
    Map<int, List<int>> axes, {
    String? skuPrefix,
  });

  /// Answers with how many were created.
  Future<Result<int>> generate(
    int productId,
    List<int> axisIds,
    List<NewVariant> variants, {
    required bool active,
  });

  Future<Result<List<VariantPrice>>> prices(int productId);

  /// All saved or none. At most 200.
  Future<Result<void>> savePrices(int productId, Map<int, Price> prices);
  Future<Result<void>> savePrice(int productId, int variantId, Price price);
  Future<Result<void>> deletePrice(int productId, int variantId);
}
