import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../domain/entities/mobile_config.dart';
import '../models/mobile_config_model.dart';

class MobileConfigRemoteDataSource {
  MobileConfigRemoteDataSource(this._dio);
  final Dio _dio;

  static const _appLanding = '/admin/settings/app-landing';
  static const _storefront = '/admin/settings/storefront';

  Future<AppLandingConfig> getAppLanding() async {
    final res = await _dio.get(_appLanding);
    return appLandingFromJson(unwrap(res) as Map<String, dynamic>);
  }

  /// Null when the server refuses it: it needs its own permission.
  Future<StoreSwitches?> getStoreSwitches() async {
    try {
      final res = await _dio.get(_storefront);
      return storeSwitchesFromJson(unwrap(res) as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) return null;
      rethrow;
    }
  }

  Future<void> putAppLanding(AppLandingConfig config) =>
      _dio.put(_appLanding, data: appLandingToJson(config));

  Future<void> putStoreSwitches(StoreSwitches switches) =>
      _dio.put(_storefront, data: storeSwitchesToJson(switches));
}
