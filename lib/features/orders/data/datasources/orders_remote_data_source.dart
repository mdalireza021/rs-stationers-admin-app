import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/paged.dart';
import '../models/order_summary_model.dart';

class OrdersRemoteDataSource {
  OrdersRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<OrderSummaryModel>> getOrders(ListParams params) async {
    final res = await _dio.get(
      '/admin/orders',
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      OrderSummaryModel.fromJson,
    );
  }
}
