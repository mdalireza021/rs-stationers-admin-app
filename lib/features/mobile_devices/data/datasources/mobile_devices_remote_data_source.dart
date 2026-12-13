import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../models/mobile_device_model.dart';

class MobileDevicesRemoteDataSource {
  MobileDevicesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<MobileDeviceModel>> getMobileDevices(ListParams params) async {
    final res = await _dio.get(
      Endpoints.mobileDevices,
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      MobileDeviceModel.fromJson,
    );
  }

  Future<MobileDeviceModel> getMobileDevice(int id) async {
    final res = await _dio.get(Endpoints.mobileDevice(id));
    return MobileDeviceModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }
}
