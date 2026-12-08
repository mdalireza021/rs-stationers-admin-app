import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../domain/entities/store_settings.dart';
import '../models/store_settings_model.dart';

class SettingsRemoteDataSource {
  SettingsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<StoreSettingsModel> getSettings() async {
    final res = await _dio.get(Endpoints.settings);
    return StoreSettingsModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }

  Future<StoreSettingsModel> putSettings(StoreSettings settings) async {
    final res = await _dio.put(
      Endpoints.settings,
      data: storeSettingsToJson(settings),
    );
    return StoreSettingsModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }
}
