import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../domain/entities/mobile_config.dart';
import '../models/mobile_config_model.dart';

class MobileConfigRemoteDataSource {
  MobileConfigRemoteDataSource(this._dio);
  final Dio _dio;

  Future<AppLandingConfig> getAppLanding() async {
    final res = await _dio.get(Endpoints.appLandingSettings);
    return appLandingFromJson(unwrap(res) as Map<String, dynamic>);
  }

  /// Null when the server refuses it: it needs its own permission.
  Future<StoreSwitches?> getStoreSwitches() async {
    try {
      final res = await _dio.get(Endpoints.storefrontSettings);
      return storeSwitchesFromJson(unwrap(res) as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) return null;
      rethrow;
    }
  }

  Future<void> putAppLanding(AppLandingConfig config) =>
      _dio.put(Endpoints.appLandingSettings, data: appLandingToJson(config));

  Future<void> putStoreSwitches(StoreSwitches switches) => _dio.put(
    Endpoints.storefrontSettings,
    data: storeSwitchesToJson(switches),
  );
}
