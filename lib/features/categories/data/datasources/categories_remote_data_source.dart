import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../models/category_summary_model.dart';

class CategoriesRemoteDataSource {
  CategoriesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<CategorySummaryModel>> getCategories() async {
    final res = await _dio.get('/admin/categories');
    return (unwrap(res) as List)
        .map((e) => CategorySummaryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
