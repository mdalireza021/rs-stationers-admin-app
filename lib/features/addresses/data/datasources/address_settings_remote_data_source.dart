import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../domain/entities/address_settings.dart';
import '../models/address_settings_model.dart';

class AddressSettingsRemoteDataSource {
  AddressSettingsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<AddressSettings> get() async => addressSettingsFromJson(
    unwrap(await _dio.get(Endpoints.addressSettings)) as Map<String, dynamic>,
  );

  Future<AddressSettings> put(AddressSettings settings) async =>
      addressSettingsFromJson(
        unwrap(
          await _dio.put(
            Endpoints.addressSettings,
            data: addressSettingsToJson(settings),
          ),
        ) as Map<String, dynamic>,
      );
}
