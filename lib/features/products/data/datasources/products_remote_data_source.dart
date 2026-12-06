import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/paged.dart';
import '../models/product_summary_model.dart';

class ProductsRemoteDataSource {
  ProductsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<ProductSummaryModel>> getProducts(ListParams params) async {
    final res = await _dio.get(
      '/admin/products',
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      ProductSummaryModel.fromJson,
    );
  }
}
