import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/shipping_method_model.dart';

class ShippingRemoteDataSource {
  ShippingRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<ShippingMethodModel>> getMethods() async {
    final res = await _dio.get(Endpoints.shippingMethods);
    return (unwrap(res) as List)
        .map((e) => ShippingMethodModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
