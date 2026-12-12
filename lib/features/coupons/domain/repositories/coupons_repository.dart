import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/coupon.dart';

abstract class CouponsRepository {
  Future<Result<Paged<Coupon>>> list(ListParams params);
  Future<Result<Coupon>> get(String id);
  Future<Result<Coupon>> create(CouponDraft draft);

  /// Changes only the fields in [changes].
  Future<Result<Coupon>> update(String id, Map<String, dynamic> changes);
  Future<Result<Coupon>> setStatus(String id, String status);

  /// Archives it: it can no longer be used, and its history stays.
  Future<Result<Coupon>> archive(String id);
  Future<Result<CouponStatistics>> statistics(String id);
  Future<Result<Paged<CouponRedemption>>> redemptions(
    String id,
    ListParams params,
  );
}
