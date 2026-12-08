import '../../../../core/result.dart';
import '../entities/shipping_method.dart';
import '../entities/shipping_rate.dart';

abstract class ShippingRepository {
  Future<Result<List<ShippingMethod>>> getMethods();

  /// Creates a method ([id] null) or replaces one.
  Future<Result<ShippingMethod>> saveMethod(int? id, ShippingMethodInput input);

  /// Deletes the method and every charge of it.
  Future<Result<void>> deleteMethod(int id);

  /// Every charge of [methodId].
  Future<Result<List<ShippingRate>>> getRates(int methodId);

  /// Creates a charge ([rateId] null) or replaces one. [districtId] null is
  /// the default charge; [cityId] null covers the whole district.
  Future<Result<ShippingRate>> saveRate({
    int? rateId,
    required int methodId,
    required int? districtId,
    required int? cityId,
    required double rate,
  });

  Future<Result<void>> deleteRate(int rateId);

  /// One charge for up to 500 districts. With [removeAreaRates] the area
  /// charges inside them are deleted too.
  Future<Result<DistrictRatesResult>> setDistrictRates({
    required int methodId,
    required List<int> districtIds,
    required double rate,
    required bool removeAreaRates,
  });
}
