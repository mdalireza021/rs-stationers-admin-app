import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/dashboard_model.dart';

class ReportsRemoteDataSource {
  ReportsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<DashboardModel> getDashboard() async {
    final res = await _dio.get(Endpoints.dashboard);
    return DashboardModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }
}
