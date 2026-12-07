import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../models/district_summary_model.dart';

class DirectoryRemoteDataSource {
  DirectoryRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<DistrictSummaryModel>> getDistricts(ListParams params) async {
    final res = await _dio.get(
      Endpoints.districts,
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      DistrictSummaryModel.fromJson,
    );
  }
}
