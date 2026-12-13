import '../../../../core/result.dart';
import '../entities/shipping_district.dart';
import '../entities/shipping_method.dart';

abstract class ShippingRepository {
  Future<Result<List<ShippingMethod>>> getMethods({
    bool includeArchived = false,
  });

  Future<Result<ShippingMethod>> getMethod(int id);

  Future<Result<ShippingMethod>> createMethod(
    ShippingMethodInput input,
    double charge,
  );

  /// Replaces everything but the charge.
  Future<Result<ShippingMethod>> updateMethod(
    int id,
    ShippingMethodInput input,
  );

  Future<Result<ShippingMethod>> setActive(int id, bool active);

  /// Refused if the charge is no longer at [expectedPriceVersion].
  Future<Result<void>> changeCharge(
    int id,
    double charge, {
    required int expectedPriceVersion,
  });

  /// Newest first.
  Future<Result<List<PriceChange>>> getPriceHistory(int id);

  /// Permanent. Refused while the method has districts.
  Future<Result<void>> archiveMethod(int id);

  Future<Result<List<ShippingDistrict>>> getDistricts({
    bool unmappedOnly = false,
  });

  /// Adds up to 500 districts to a method, moving those on another one.
  Future<Result<void>> assignDistricts(int methodId, List<int> districtIds);

  Future<Result<void>> removeDistrict(int districtId);
}
