import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/entities/shipping_rate.dart';
import '../../domain/repositories/shipping_repository.dart';
import '../datasources/shipping_remote_data_source.dart';

class ShippingRepositoryImpl implements ShippingRepository {
  ShippingRepositoryImpl(this._remote);
  final ShippingRemoteDataSource _remote;

  @override
  Future<Result<List<ShippingMethod>>> getMethods() =>
      guard(() => _remote.getMethods());

  @override
  Future<Result<ShippingMethod>> saveMethod(
    int? id,
    ShippingMethodInput input,
  ) => guard(() => _remote.saveMethod(id, input));

  @override
  Future<Result<void>> deleteMethod(int id) =>
      guard(() => _remote.deleteMethod(id));

  @override
  Future<Result<List<ShippingRate>>> getRates(int methodId) =>
      guard(() => _remote.getAllRates(methodId));

  @override
  Future<Result<ShippingRate>> saveRate({
    int? rateId,
    required int methodId,
    required int? districtId,
    required int? cityId,
    required double rate,
  }) => guard(
    () => _remote.saveRate(
      rateId: rateId,
      methodId: methodId,
      districtId: districtId,
      cityId: cityId,
      rate: rate,
    ),
  );

  @override
  Future<Result<void>> deleteRate(int rateId) =>
      guard(() => _remote.deleteRate(rateId));

  @override
  Future<Result<DistrictRatesResult>> setDistrictRates({
    required int methodId,
    required List<int> districtIds,
    required double rate,
    required bool removeAreaRates,
  }) => guard(
    () => _remote.setDistrictRates(
      methodId: methodId,
      districtIds: districtIds,
      rate: rate,
      removeAreaRates: removeAreaRates,
    ),
  );
}
