import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/entities/shipping_rate.dart';
import '../models/shipping_method_model.dart';
import '../models/shipping_rate_model.dart';

class ShippingRemoteDataSource {
  ShippingRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<ShippingMethodModel>> getMethods() async {
    final res = await _dio.get(Endpoints.shippingMethods);
    return (unwrap(res) as List)
        .map((e) => ShippingMethodModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Creates a method ([id] null) or replaces one.
  Future<ShippingMethodModel> saveMethod(
    int? id,
    ShippingMethodInput input,
  ) async {
    final body = shippingMethodInputToJson(input);
    final res = id == null
        ? await _dio.post(Endpoints.shippingMethods, data: body)
        : await _dio.put(Endpoints.shippingMethod(id), data: body);
    return ShippingMethodModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }

  /// Deletes the method and every charge of it.
  Future<void> deleteMethod(int id) async =>
      unwrap(await _dio.delete(Endpoints.shippingMethod(id)));

  /// Every charge of [methodId], all pages of them (the API pages at most 100).
  Future<List<ShippingRate>> getAllRates(int methodId) async {
    final out = <ShippingRate>[];
    var page = 1;
    while (true) {
      final res = await _dio.get(
        Endpoints.shippingRates,
        queryParameters: {
          'shippingMethodId': methodId,
          'pageNumber': page,
          'pageSize': 100,
        },
      );
      final p = Paged.fromJson(
        unwrap(res) as Map<String, dynamic>,
        shippingRateFromJson,
      );
      out.addAll(p.items);
      if (!p.hasMore || p.items.isEmpty) return out;
      page++;
    }
  }

  /// Creates a charge ([rateId] null) or replaces one. [districtId] null is
  /// the method's default; [cityId] null is the whole district.
  Future<ShippingRate> saveRate({
    int? rateId,
    required int methodId,
    required int? districtId,
    required int? cityId,
    required double rate,
  }) async {
    final body = {
      'shippingMethodId': methodId,
      'districtId': districtId,
      'cityId': districtId == null ? null : cityId,
      'rate': rate,
    };
    final res = rateId == null
        ? await _dio.post(Endpoints.shippingRates, data: body)
        : await _dio.put(Endpoints.shippingRate(rateId), data: body);
    return shippingRateFromJson(unwrap(res) as Map<String, dynamic>);
  }

  Future<void> deleteRate(int rateId) async =>
      unwrap(await _dio.delete(Endpoints.shippingRate(rateId)));

  /// One charge for up to 500 districts; creates or replaces each.
  Future<DistrictRatesResult> setDistrictRates({
    required int methodId,
    required List<int> districtIds,
    required double rate,
    required bool removeAreaRates,
  }) async {
    final res = await _dio.put(
      Endpoints.shippingDistrictRates,
      data: {
        'shippingMethodId': methodId,
        'districtIds': districtIds,
        'rate': rate,
        'removeAreaRates': removeAreaRates,
      },
    );
    return districtRatesResultFromJson(unwrap(res) as Map<String, dynamic>);
  }
}
