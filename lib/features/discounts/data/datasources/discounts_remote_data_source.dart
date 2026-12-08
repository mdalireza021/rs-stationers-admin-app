import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../models/discount_summary_model.dart';

class DiscountsRemoteDataSource {
  DiscountsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<DiscountSummaryModel>> getDiscounts(ListParams params) async {
    final res = await _dio.get(
      Endpoints.discounts,
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      DiscountSummaryModel.fromJson,
    );
  }
}
