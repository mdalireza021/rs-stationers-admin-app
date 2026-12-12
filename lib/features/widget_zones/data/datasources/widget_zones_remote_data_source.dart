import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/catalog.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/format.dart';
import '../../../catalog_products/data/datasources/catalog_products_remote_data_source.dart';
import '../../domain/entities/widget_zone.dart';

/// The most a zone holds, and the most a list request returns.
const _pageMax = 100;

WidgetZone zoneFromJson(Map<String, dynamic> j) => WidgetZone(
  zoneId: jsonInt(j['zoneId'])!,
  name: j['name'] as String,
  systemName: (j['systemName'] as String?) ?? '',
  description: j['description'] as String?,
  isActive: j['isActive'] as bool? ?? false,
  isLive: j['isLive'] as bool? ?? false,
  displayOrder: jsonInt(j['displayOrder']) ?? 0,
  startsAt: parseDate(j['startsAt']),
  endsAt: parseDate(j['endsAt']),
  productCount: jsonInt(j['productCount']) ?? 0,
  unavailableCount: jsonInt(j['unavailableCount']) ?? 0,
  createdAt: parseDate(j['createdAt']),
  updatedAt: parseDate(j['updatedAt']),
);

ZoneProduct zoneProductFromJson(Map<String, dynamic> j) => ZoneProduct(
  product: productSummaryFromJson(j),
  position: jsonInt(j['position']) ?? 0,
  isAvailable: j['isAvailable'] as bool? ?? false,
  assignedAt: parseDate(j['assignedAt']),
);

ProductCandidate candidateFromJson(Map<String, dynamic> j) => ProductCandidate(
  product: productSummaryFromJson(j),
  assigned: j['assigned'] as bool? ?? false,
);

ZoneProducts zoneProductsFromJson(Map<String, dynamic> j) => ZoneProducts(
  zoneFromJson(j['zone'] as Map<String, dynamic>),
  jsonList(j['products'], zoneProductFromJson),
);

class WidgetZonesRemoteDataSource {
  WidgetZonesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<WidgetZone>> list() async {
    final data = jsonMap(
      await _dio.get(
        Endpoints.widgetZones,
        queryParameters: {'pageNumber': 1, 'pageSize': _pageMax},
      ),
    );
    return jsonList(data['items'], zoneFromJson);
  }

  Future<WidgetZone> get(int id) async =>
      zoneFromJson(jsonMap(await _dio.get(Endpoints.widgetZone(id))));

  Future<WidgetZone> create(WidgetZoneDraft draft) async => zoneFromJson(
    jsonMap(await _dio.post(Endpoints.widgetZones, data: draft.toCreateJson())),
  );

  Future<WidgetZone> update(int id, Map<String, dynamic> changes) async =>
      zoneFromJson(
        jsonMap(await _dio.patch(Endpoints.widgetZone(id), data: changes)),
      );

  Future<WidgetZone> setActive(int id, bool isActive) async => zoneFromJson(
    jsonMap(
      await _dio.patch(
        Endpoints.widgetZoneStatus(id),
        data: {'isActive': isActive},
      ),
    ),
  );

  Future<void> delete(int id) async {
    await _dio.delete(Endpoints.widgetZone(id));
  }

  Future<List<WidgetZone>> reorder(List<int> zoneIds) async {
    final data = unwrap(
      await _dio.put(Endpoints.widgetZonesOrder, data: {'zoneIds': zoneIds}),
    );
    return jsonList(data, zoneFromJson);
  }

  Future<List<ZoneProduct>> products(int id) async {
    final data = jsonMap(
      await _dio.get(
        Endpoints.widgetZoneProducts(id),
        queryParameters: {'pageNumber': 1, 'pageSize': _pageMax},
      ),
    );
    return jsonList(data['items'], zoneProductFromJson);
  }

  Future<ZoneProducts> addProducts(int id, List<int> productIds) async =>
      zoneProductsFromJson(
        jsonMap(
          await _dio.post(
            Endpoints.widgetZoneProducts(id),
            data: {'productIds': productIds},
          ),
        ),
      );

  Future<ZoneProducts> replaceProducts(int id, List<int> productIds) async =>
      zoneProductsFromJson(
        jsonMap(
          await _dio.put(
            Endpoints.widgetZoneProducts(id),
            data: {'productIds': productIds},
          ),
        ),
      );

  /// The ids go in the body of the DELETE.
  Future<ZoneProducts> removeProducts(int id, List<int> productIds) async =>
      zoneProductsFromJson(
        jsonMap(
          await _dio.delete(
            Endpoints.widgetZoneProducts(id),
            data: {'productIds': productIds},
          ),
        ),
      );

  Future<ZoneProducts> reorderProducts(int id, List<int> productIds) async =>
      zoneProductsFromJson(
        jsonMap(
          await _dio.put(
            Endpoints.widgetZoneProductsOrder(id),
            data: {'productIds': productIds},
          ),
        ),
      );

  Future<ZoneProducts> removeProduct(int id, int productId) async =>
      zoneProductsFromJson(
        jsonMap(await _dio.delete(Endpoints.widgetZoneProduct(id, productId))),
      );

  Future<ZoneProducts> moveProduct(int id, int productId, int position) async =>
      zoneProductsFromJson(
        jsonMap(
          await _dio.patch(
            Endpoints.widgetZoneProductPosition(id, productId),
            data: {'position': position},
          ),
        ),
      );

  Future<Paged<ProductCandidate>> candidates(int id, ListParams p) async =>
      catalogPage(
        unwrap(
          await _dio.get(
            Endpoints.widgetZoneCandidates(id),
            queryParameters: catalogQuery(p),
          ),
        ),
        p,
        candidateFromJson,
      );
}
