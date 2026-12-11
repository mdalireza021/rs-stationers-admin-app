import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/catalog.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/format.dart';
import '../../domain/entities/stock.dart';

Stock stockFromJson(Map<String, dynamic> j) => Stock(
  variantId: jsonInt(j['variantId'])!,
  sku: j['sku'] as String? ?? '',
  productId: jsonInt(j['productId']) ?? 0,
  productName: j['productName'] as String? ?? '',
  onHand: jsonInt(j['onHandQty']) ?? 0,
  reserved: jsonInt(j['reservedQty']) ?? 0,
  safety: jsonInt(j['safetyStockQty']) ?? 0,
  available: jsonInt(j['availableQty']) ?? 0,
  lowStockThreshold: jsonInt(j['lowStockThreshold']),
  allowBackorder: j['allowBackorder'] as bool? ?? false,
  backorderLimit: jsonInt(j['backorderLimit']),
  status: StockStatus.fromCode(j['status'] as String?),
);

StockMovement movementFromJson(Map<String, dynamic> j) => StockMovement(
  type: j['type'] as String,
  onHandDelta: jsonInt(j['onHandDelta']) ?? 0,
  reservedDelta: jsonInt(j['reservedDelta']) ?? 0,
  safetyDelta: jsonInt(j['safetyStockDelta']) ?? 0,
  onHandAfter: jsonInt(j['onHandAfter']) ?? 0,
  reservedAfter: jsonInt(j['reservedAfter']) ?? 0,
  orderId: jsonInt(j['orderId']),
  note: j['note'] as String?,
  createdAt: parseDate(j['createdAt']),
);

Reservation reservationFromJson(Map<String, dynamic> j) => Reservation(
  id: jsonInt(j['reservationId'])!,
  reference: j['reference'] as String?,
  status: j['status'] as String,
  expiresAt: parseDate(j['expiresAt']),
  orderId: jsonInt(j['orderId']),
  createdAt: parseDate(j['createdAt']),
  items: jsonList(
    j['items'],
    (i) => (
      variantId: jsonInt(i['variantId'])!,
      sku: i['sku'] as String? ?? '',
      quantity: jsonInt(i['quantity']) ?? 0,
    ),
  ),
);

Map<String, dynamic> adjustmentsToJson(
  String requestId,
  List<Adjustment> items,
) => {
  'requestId': requestId,
  'items': [
    for (final a in items)
      {
        'variantId': a.variantId,
        'type': a.type.code,
        'quantity': a.quantity,
        'note': ?a.note,
      },
  ],
};

class InventoryRemoteDataSource {
  InventoryRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<T>> _page<T>(
    String path,
    ListParams p,
    T Function(Map<String, dynamic>) item,
  ) async => catalogPage(
    unwrap(await _dio.get(path, queryParameters: catalogQuery(p))),
    p,
    item,
  );

  Future<Paged<Stock>> list(ListParams p, bool lowOnly) => _page(
    lowOnly ? '${Endpoints.inventory}/low-stock' : Endpoints.inventory,
    p,
    stockFromJson,
  );

  Future<Stock> get(int variantId) async => stockFromJson(
    jsonMap(await _dio.get('${Endpoints.inventory}/$variantId')),
  );

  Future<void> adjust(String requestId, List<Adjustment> items) async => unwrap(
    await _dio.post(
      '${Endpoints.inventory}/adjustments',
      data: adjustmentsToJson(requestId, items),
    ),
  );

  Future<Stock> saveSettings(int variantId, StockSettings s) async =>
      stockFromJson(
        jsonMap(
          await _dio.put(
            '${Endpoints.inventory}/$variantId/settings',
            data: {
              'safetyStockQty': ?s.safetyStock,
              'lowStockThreshold': ?s.lowStockThreshold,
              'allowBackorder': s.allowBackorder,
              'backorderLimit': ?s.backorderLimit,
            },
          ),
        ),
      );

  Future<Paged<StockMovement>> movements(int variantId, ListParams p) =>
      _page('${Endpoints.inventory}/$variantId/movements', p, movementFromJson);

  Future<Paged<Reservation>> reservations(ListParams p) =>
      _page(Endpoints.reservations, p, reservationFromJson);

  Future<Reservation> reservation(int id) async => reservationFromJson(
    jsonMap(await _dio.get('${Endpoints.reservations}/$id')),
  );

  Future<Reservation> release(int id) async => reservationFromJson(
    jsonMap(await _dio.post('${Endpoints.reservations}/$id/release')),
  );
}
