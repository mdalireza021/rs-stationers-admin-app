import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/system_info_model.dart';

class MaintenanceRemoteDataSource {
  MaintenanceRemoteDataSource(this._dio);
  final Dio _dio;

  Future<SystemInfoModel> getSystemInfo() async {
    final res = await _dio.get(Endpoints.systemInfo);
    return SystemInfoModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }
}
