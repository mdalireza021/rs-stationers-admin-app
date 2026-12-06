import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/paged.dart';
import '../models/cart_summary_model.dart';

class CurrentCartsRemoteDataSource {
  CurrentCartsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<CartSummaryModel>> getCarts(ListParams params) async {
    final res = await _dio.get(
      '/admin/shopping-carts',
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      CartSummaryModel.fromJson,
    );
  }
}
