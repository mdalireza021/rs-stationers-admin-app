import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/place_input.dart';
import '../models/city_model.dart';
import '../models/district_detail_model.dart';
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

  /// A district with every city of it, published or not.
  Future<DistrictDetailModel> getDistrict(int districtId) async =>
      DistrictDetailModel.fromJson(
        unwrap(await _dio.get(Endpoints.district(districtId)))
            as Map<String, dynamic>,
      );

  /// Creates a district ([districtId] null) or replaces one.
  Future<DistrictDetailModel> saveDistrict(
    int? districtId,
    PlaceInput input,
  ) async {
    final body = placeInputToJson(input);
    final res = districtId == null
        ? await _dio.post(Endpoints.districts, data: body)
        : await _dio.put(Endpoints.district(districtId), data: body);
    return DistrictDetailModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }

  Future<void> deleteDistrict(int districtId) async =>
      unwrap(await _dio.delete(Endpoints.district(districtId)));

  /// Every city of [districtId], published or not.
  Future<List<CityModel>> getCities(int districtId) async {
    final res = await _dio.get(Endpoints.districtCities(districtId));
    return (unwrap(res) as List? ?? const [])
        .map((e) => CityModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CityModel> getCity(int cityId) async => CityModel.fromJson(
    unwrap(await _dio.get(Endpoints.city(cityId))) as Map<String, dynamic>,
  );

  Future<CityModel> createCity(int districtId, PlaceInput input) async =>
      CityModel.fromJson(
        unwrap(
          await _dio.post(
            Endpoints.districtCities(districtId),
            data: placeInputToJson(input),
          ),
        ) as Map<String, dynamic>,
      );

  Future<CityModel> updateCity(int cityId, PlaceInput input) async =>
      CityModel.fromJson(
        unwrap(
          await _dio.put(Endpoints.city(cityId), data: placeInputToJson(input)),
        ) as Map<String, dynamic>,
      );

  Future<void> deleteCity(int cityId) async =>
      unwrap(await _dio.delete(Endpoints.city(cityId)));
}
