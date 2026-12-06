import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../domain/entities/manufacturer_detail.dart';
import '../models/manufacturer_detail_model.dart';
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

  Future<ManufacturerDetail> getManufacturer(int id) async =>
      manufacturerDetailFromJson(
        unwrap(await _dio.get('/admin/manufacturers/$id'))
            as Map<String, dynamic>,
      );

  Future<ManufacturerDetail> saveManufacturer(
    int? id,
    ManufacturerInput input,
  ) async {
    final body = manufacturerInputToJson(input);
    final res = id == null
        ? await _dio.post('/admin/manufacturers', data: body)
        : await _dio.put('/admin/manufacturers/$id', data: body);
    return manufacturerDetailFromJson(unwrap(res) as Map<String, dynamic>);
  }

  Future<void> deleteManufacturer(int id) async =>
      unwrap(await _dio.delete('/admin/manufacturers/$id'));
}
