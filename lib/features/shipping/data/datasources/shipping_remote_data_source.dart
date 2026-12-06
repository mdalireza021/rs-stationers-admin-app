import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../models/shipping_method_model.dart';

class ShippingRemoteDataSource {
  ShippingRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<ShippingMethodModel>> getMethods() async {
    final res = await _dio.get('/admin/shipping/methods');
    return (unwrap(res) as List)
        .map((e) => ShippingMethodModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
