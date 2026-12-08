import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../models/city_model.dart';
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

  /// Every district, all pages of them (the API pages at most 100).
  Future<List<DistrictSummaryModel>> getAllDistricts() async {
    final out = <DistrictSummaryModel>[];
    var page = 1;
    while (true) {
      final p = await getDistricts(ListParams(page: page, pageSize: 100));
      out.addAll(p.items);
      if (!p.hasMore || p.items.isEmpty) return out;
      page++;
    }
  }

  /// Every city of [districtId], published or not.
  Future<List<CityModel>> getCities(int districtId) async {
    final res = await _dio.get(Endpoints.districtCities(districtId));
    return (unwrap(res) as List? ?? const [])
        .map((e) => CityModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
