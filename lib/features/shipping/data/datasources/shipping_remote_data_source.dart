import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../domain/entities/shipping_district.dart';
import '../../domain/entities/shipping_method.dart';
import '../models/shipping_method_model.dart';

class ShippingRemoteDataSource {
  ShippingRemoteDataSource(this._dio);
  final Dio _dio;

  List<T> _list<T>(
    Response<dynamic> res,
    T Function(Map<String, dynamic>) fromJson,
  ) => [
    for (final e in unwrap(res) as List) fromJson(e as Map<String, dynamic>),
  ];

  ShippingMethod _method(Response<dynamic> res) =>
      shippingMethodFromJson(unwrap(res) as Map<String, dynamic>);

  Future<List<ShippingMethod>> getMethods({
    bool includeArchived = false,
  }) async => _list(
    await _dio.get(
      Endpoints.shippingMethods,
      queryParameters: {if (includeArchived) 'includeArchived': true},
    ),
    shippingMethodFromJson,
  );

  Future<ShippingMethod> getMethod(int id) async =>
      _method(await _dio.get(Endpoints.shippingMethod(id)));

  Future<ShippingMethod> createMethod(
    ShippingMethodInput input,
    double charge,
  ) async => _method(
    await _dio.post(
      Endpoints.shippingMethods,
      data: {...shippingMethodInputToJson(input), 'charge': charge},
    ),
  );

  Future<ShippingMethod> updateMethod(
    int id,
    ShippingMethodInput input,
  ) async => _method(
    await _dio.put(
      Endpoints.shippingMethod(id),
      data: shippingMethodInputToJson(input),
    ),
  );

  Future<ShippingMethod> setActive(int id, bool active) async => _method(
    await _dio.patch(
      Endpoints.shippingMethodStatus(id),
      data: {'active': active},
    ),
  );

  Future<void> changeCharge(
    int id,
    double charge, {
    required int expectedPriceVersion,
  }) async => unwrap(
    await _dio.put(
      Endpoints.shippingMethodCharge(id),
      data: {'charge': charge, 'expectedPriceVersion': expectedPriceVersion},
    ),
  );

  Future<List<PriceChange>> getPriceHistory(int id) async => _list(
    await _dio.get(Endpoints.shippingPriceHistory(id)),
    priceChangeFromJson,
  );

  Future<void> archiveMethod(int id) async =>
      unwrap(await _dio.delete(Endpoints.shippingMethod(id)));

  Future<List<ShippingDistrict>> getDistricts({
    bool unmappedOnly = false,
  }) async => _list(
    await _dio.get(
      Endpoints.shippingDistricts,
      queryParameters: {if (unmappedOnly) 'unmapped': true},
    ),
    shippingDistrictFromJson,
  );

  Future<void> assignDistricts(int methodId, List<int> districtIds) async =>
      unwrap(
        await _dio.put(
          Endpoints.shippingMethodDistricts(methodId),
          data: {'districtIds': districtIds},
        ),
      );

  Future<void> removeDistrict(int districtId) async =>
      unwrap(await _dio.delete(Endpoints.shippingDistrict(districtId)));
}
