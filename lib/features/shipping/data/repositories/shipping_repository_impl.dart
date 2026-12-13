import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/shipping_district.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/repositories/shipping_repository.dart';
import '../datasources/shipping_remote_data_source.dart';

class ShippingRepositoryImpl implements ShippingRepository {
  ShippingRepositoryImpl(this._remote);
  final ShippingRemoteDataSource _remote;

  @override
  Future<Result<List<ShippingMethod>>> getMethods({
    bool includeArchived = false,
  }) => guard(() => _remote.getMethods(includeArchived: includeArchived));

  @override
  Future<Result<ShippingMethod>> getMethod(int id) =>
      guard(() => _remote.getMethod(id));

  @override
  Future<Result<ShippingMethod>> createMethod(
    ShippingMethodInput input,
    double charge,
  ) => guard(() => _remote.createMethod(input, charge));

  @override
  Future<Result<ShippingMethod>> updateMethod(
    int id,
    ShippingMethodInput input,
  ) => guard(() => _remote.updateMethod(id, input));

  @override
  Future<Result<ShippingMethod>> setActive(int id, bool active) =>
      guard(() => _remote.setActive(id, active));

  @override
  Future<Result<void>> changeCharge(
    int id,
    double charge, {
    required int expectedPriceVersion,
  }) => guard(
    () => _remote.changeCharge(
      id,
      charge,
      expectedPriceVersion: expectedPriceVersion,
    ),
  );

  @override
  Future<Result<List<PriceChange>>> getPriceHistory(int id) =>
      guard(() => _remote.getPriceHistory(id));

  @override
  Future<Result<void>> archiveMethod(int id) =>
      guard(() => _remote.archiveMethod(id));

  @override
  Future<Result<List<ShippingDistrict>>> getDistricts({
    bool unmappedOnly = false,
  }) => guard(() => _remote.getDistricts(unmappedOnly: unmappedOnly));

  @override
  Future<Result<void>> assignDistricts(int methodId, List<int> districtIds) =>
      guard(() => _remote.assignDistricts(methodId, districtIds));

  @override
  Future<Result<void>> removeDistrict(int districtId) =>
      guard(() => _remote.removeDistrict(districtId));
}
