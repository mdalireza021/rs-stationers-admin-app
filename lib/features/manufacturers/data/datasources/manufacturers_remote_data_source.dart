import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../models/manufacturer_summary_model.dart';

class ManufacturersRemoteDataSource {
  ManufacturersRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<ManufacturerSummaryModel>> getManufacturers() async {
    final res = await _dio.get('/admin/manufacturers');
    return (unwrap(res) as List)
        .map(
          (e) => ManufacturerSummaryModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }
}
