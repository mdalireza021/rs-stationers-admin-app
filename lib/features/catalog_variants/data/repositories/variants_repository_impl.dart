import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/variant.dart';
import '../../domain/repositories/variants_repository.dart';
import '../datasources/variants_remote_data_source.dart';

class VariantsRepositoryImpl implements VariantsRepository {
  VariantsRepositoryImpl(this._remote);
  final VariantsRemoteDataSource _remote;

  @override
  Future<Result<List<Variant>>> list(int productId) =>
      guard(() => _remote.list(productId));

  @override
  Future<Result<Variant>> get(int productId, int variantId) =>
      guard(() => _remote.get(productId, variantId));

  @override
  Future<Result<Variant>> save(int productId, Variant variant) =>
      guard(() => _remote.save(productId, variant));

  @override
  Future<Result<void>> delete(int productId, int variantId) =>
      guard(() => _remote.delete(productId, variantId));

  @override
  Future<Result<List<VariantAxis>>> axes(int productId) =>
      guard(() => _remote.axes(productId));

  @override
  Future<Result<List<VariantAxis>>> saveAxes(
    int productId,
    List<VariantAxis> axes,
  ) => guard(() => _remote.saveAxes(productId, axes));

  @override
  Future<Result<List<Combination>>> preview(
    int productId,
    Map<int, List<int>> axes, {
    String? skuPrefix,
  }) => guard(() => _remote.preview(productId, axes, skuPrefix));

  @override
  Future<Result<int>> generate(
    int productId,
    List<int> axisIds,
    List<NewVariant> variants, {
    required bool active,
  }) => guard(() => _remote.generate(productId, axisIds, variants, active));

  @override
  Future<Result<List<VariantPrice>>> prices(int productId) =>
      guard(() => _remote.prices(productId));

  @override
  Future<Result<void>> savePrices(int productId, Map<int, Price> prices) =>
      guard(() => _remote.savePrices(productId, prices));

  @override
  Future<Result<void>> savePrice(int productId, int variantId, Price price) =>
      guard(() => _remote.savePrice(productId, variantId, price));

  @override
  Future<Result<void>> deletePrice(int productId, int variantId) =>
      guard(() => _remote.deletePrice(productId, variantId));
}
