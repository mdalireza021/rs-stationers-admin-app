import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/providers.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/coupons_remote_data_source.dart';
import '../../data/repositories/coupons_repository_impl.dart';
import '../../domain/entities/coupon.dart';
import '../../domain/repositories/coupons_repository.dart';

final couponsRepositoryProvider = Provider<CouponsRepository>(
  (ref) =>
      CouponsRepositoryImpl(CouponsRemoteDataSource(ref.watch(dioProvider))),
);

class _CouponsController extends PagedController<Coupon> {
  @override
  Future<Paged<Coupon>> fetch(ListParams params) async =>
      (await ref.read(couponsRepositoryProvider).list(params)).getOrThrow();
}

final couponsListProvider =
    AsyncNotifierProvider<PagedController<Coupon>, PagedState<Coupon>>(
      _CouponsController.new,
    );

final couponProvider = FutureProvider.autoDispose.family<Coupon, String>(
  (ref, id) async =>
      (await ref.watch(couponsRepositoryProvider).get(id)).getOrThrow(),
);

final couponStatisticsProvider = FutureProvider.autoDispose
    .family<CouponStatistics, String>(
      (ref, id) async =>
          (await ref.watch(couponsRepositoryProvider).statistics(id))
              .getOrThrow(),
    );

/// One page of a coupon's redemptions.
final couponRedemptionsProvider = FutureProvider.autoDispose
    .family<Paged<CouponRedemption>, ({String id, int page})>(
      (ref, k) async =>
          (await ref
                  .watch(couponsRepositoryProvider)
                  .redemptions(k.id, ListParams(page: k.page, pageSize: 10)))
              .getOrThrow(),
    );

/// After any change to a coupon: the list and the coupon's own screens.
void invalidateCoupons(WidgetRef ref, [String? id]) {
  ref.invalidate(couponsListProvider);
  if (id != null) {
    ref.invalidate(couponProvider(id));
    ref.invalidate(couponStatisticsProvider(id));
    ref.invalidate(couponRedemptionsProvider);
  }
}
