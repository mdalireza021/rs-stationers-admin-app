import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/catalog.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/format.dart';
import '../../domain/entities/coupon.dart';

List<CouponTarget> _targets(dynamic v) => jsonList(
  v,
  (j) => CouponTarget(
    jsonInt(j['id']) ?? 0,
    (j['name'] as String?) ?? '',
    email: j['email'] as String?,
  ),
);

String _money(dynamic v, [String fallback = '0']) => v?.toString() ?? fallback;

Coupon couponFromJson(Map<String, dynamic> j) => Coupon(
  id: j['id'] as String,
  code: j['code'] as String,
  name: j['name'] as String,
  description: j['description'] as String?,
  discountType: DiscountType.from(j['discountType'] as String?),
  discountValue: _money(j['discountValue']),
  minimumOrderAmount: _money(j['minimumOrderAmount']),
  maximumDiscountAmount: j['maximumDiscountAmount']?.toString(),
  startsAt: parseDate(j['startsAt']),
  expiresAt: parseDate(j['expiresAt']),
  totalUsageLimit: jsonInt(j['totalUsageLimit']),
  perCustomerUsageLimit: jsonInt(j['perCustomerUsageLimit']),
  firstOrderOnly: j['firstOrderOnly'] as bool? ?? false,
  applicabilityScope: CouponScope.from(j['applicabilityScope'] as String?),
  status: j['status'] as String? ?? CouponStatus.draft,
  isPublic: j['isPublic'] as bool? ?? false,
  usageCount: jsonInt(j['usageCount']) ?? 0,
  products: _targets(j['products']),
  categories: _targets(j['categories']),
  customers: _targets(j['customers']),
  createdAt: parseDate(j['createdAt']),
  updatedAt: parseDate(j['updatedAt']),
  archivedAt: parseDate(j['archivedAt']),
);

CouponStatistics statisticsFromJson(Map<String, dynamic> j) => CouponStatistics(
  reserved: jsonInt(j['reserved']) ?? 0,
  redeemed: jsonInt(j['redeemed']) ?? 0,
  released: jsonInt(j['released']) ?? 0,
  expired: jsonInt(j['expired']) ?? 0,
  usageCount: jsonInt(j['usageCount']) ?? 0,
  totalUsageLimit: jsonInt(j['totalUsageLimit']),
  remainingUses: jsonInt(j['remainingUses']),
  customerCount: jsonInt(j['customerCount']) ?? 0,
  redeemedDiscountTotal: _money(j['redeemedDiscountTotal']),
  redeemedShippingDiscountTotal: _money(j['redeemedShippingDiscountTotal']),
  reservedDiscountTotal: _money(j['reservedDiscountTotal']),
  reservedShippingDiscountTotal: _money(j['reservedShippingDiscountTotal']),
  lastRedeemedAt: parseDate(j['lastRedeemedAt']),
);

CouponRedemption redemptionFromJson(Map<String, dynamic> j) {
  final customer = (j['customer'] as Map<String, dynamic>?) ?? const {};
  return CouponRedemption(
    id: j['id'] as String,
    orderId: jsonInt(j['orderId']) ?? 0,
    orderNumber: (j['orderNumber'] as String?) ?? '',
    customerName: (customer['name'] as String?) ?? '',
    customerEmail: customer['email'] as String?,
    status: j['status'] as String? ?? '',
    discountAmount: _money(j['discountAmount']),
    shippingDiscountAmount: _money(j['shippingDiscountAmount']),
    reservedAt: parseDate(j['reservedAt']),
    redeemedAt: parseDate(j['redeemedAt']),
    lines: jsonList(
      j['lines'],
      (l) => RedemptionLine(
        productId: jsonInt(l['productId']) ?? 0,
        variantId: jsonInt(l['variantId']) ?? 0,
        quantity: jsonInt(l['quantity']) ?? 0,
        lineSubtotal: _money(l['lineSubtotal']),
        discountAmount: _money(l['discountAmount']),
      ),
    ),
  );
}

class CouponsRemoteDataSource {
  CouponsRemoteDataSource(this._dio);
  final Dio _dio;

  /// The coupon rules answer 422 when the settings contradict each other:
  /// that is a form problem like a 400, with the same `errors` list.
  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      final res = e.response;
      final body = res?.data;
      if (res?.statusCode == 422 && body is Map) {
        final message = (body['message'] ?? 'Some values are not valid.')
            .toString();
        final list = body['errors'];
        throw ValidationFailure(message, [
          if (list is List) ...list.map((x) => x.toString()),
        ]);
      }
      rethrow;
    }
  }

  Future<Paged<Coupon>> list(ListParams p) => _call(
    () async => catalogPage(
      unwrap(
        await _dio.get(Endpoints.coupons, queryParameters: catalogQuery(p)),
      ),
      p,
      couponFromJson,
    ),
  );

  Future<Coupon> get(String id) => _call(
    () async => couponFromJson(jsonMap(await _dio.get(Endpoints.coupon(id)))),
  );

  Future<Coupon> create(CouponDraft draft) => _call(
    () async => couponFromJson(
      jsonMap(await _dio.post(Endpoints.coupons, data: draft.toCreateJson())),
    ),
  );

  Future<Coupon> update(String id, Map<String, dynamic> changes) => _call(
    () async => couponFromJson(
      jsonMap(await _dio.patch(Endpoints.coupon(id), data: changes)),
    ),
  );

  Future<Coupon> setStatus(String id, String status) => _call(
    () async => couponFromJson(
      jsonMap(
        await _dio.patch(Endpoints.couponStatus(id), data: {'status': status}),
      ),
    ),
  );

  Future<Coupon> archive(String id) => _call(
    () async =>
        couponFromJson(jsonMap(await _dio.delete(Endpoints.coupon(id)))),
  );

  Future<CouponStatistics> statistics(String id) => _call(
    () async => statisticsFromJson(
      jsonMap(await _dio.get(Endpoints.couponStatistics(id))),
    ),
  );

  Future<Paged<CouponRedemption>> redemptions(String id, ListParams p) => _call(
    () async => catalogPage(
      unwrap(
        await _dio.get(
          Endpoints.couponRedemptions(id),
          queryParameters: catalogQuery(p),
        ),
      ),
      p,
      redemptionFromJson,
    ),
  );
}
