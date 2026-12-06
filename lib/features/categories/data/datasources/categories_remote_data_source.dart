import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../domain/entities/category_detail.dart';
import '../models/category_detail_model.dart';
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

  Future<CategoryDetail> getCategory(int id) async => categoryDetailFromJson(
    unwrap(await _dio.get('/admin/categories/$id')) as Map<String, dynamic>,
  );

  Future<CategoryDetail> saveCategory(int? id, CategoryInput input) async {
    final body = categoryInputToJson(input);
    final res = id == null
        ? await _dio.post('/admin/categories', data: body)
        : await _dio.put('/admin/categories/$id', data: body);
    return categoryDetailFromJson(unwrap(res) as Map<String, dynamic>);
  }

  Future<void> deleteCategory(int id) async =>
      unwrap(await _dio.delete('/admin/categories/$id'));
}
