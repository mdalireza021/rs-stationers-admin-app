import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/coupon.dart';
import '../../domain/repositories/coupons_repository.dart';
import '../datasources/coupons_remote_data_source.dart';

class CouponsRepositoryImpl implements CouponsRepository {
  CouponsRepositoryImpl(this._remote);
  final CouponsRemoteDataSource _remote;

  @override
  Future<Result<Paged<Coupon>>> list(ListParams params) =>
      guard(() => _remote.list(params));

  @override
  Future<Result<Coupon>> get(String id) => guard(() => _remote.get(id));

  @override
  Future<Result<Coupon>> create(CouponDraft draft) =>
      guard(() => _remote.create(draft));

  @override
  Future<Result<Coupon>> update(String id, Map<String, dynamic> changes) =>
      guard(() => _remote.update(id, changes));

  @override
  Future<Result<Coupon>> setStatus(String id, String status) =>
      guard(() => _remote.setStatus(id, status));

  @override
  Future<Result<Coupon>> archive(String id) => guard(() => _remote.archive(id));

  @override
  Future<Result<CouponStatistics>> statistics(String id) =>
      guard(() => _remote.statistics(id));

  @override
  Future<Result<Paged<CouponRedemption>>> redemptions(
    String id,
    ListParams params,
  ) => guard(() => _remote.redemptions(id, params));
}
