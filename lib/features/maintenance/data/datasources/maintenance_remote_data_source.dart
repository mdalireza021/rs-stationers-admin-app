import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../models/system_info_model.dart';

class MaintenanceRemoteDataSource {
  MaintenanceRemoteDataSource(this._dio);
  final Dio _dio;

  Future<SystemInfoModel> getSystemInfo() async {
    final res = await _dio.get('/admin/maintenance/system-info');
    return SystemInfoModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }
}
