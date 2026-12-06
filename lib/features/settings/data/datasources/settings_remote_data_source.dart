import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../models/store_settings_model.dart';

class SettingsRemoteDataSource {
  SettingsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<StoreSettingsModel> getSettings() async {
    final res = await _dio.get('/admin/settings');
    return StoreSettingsModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }
}
