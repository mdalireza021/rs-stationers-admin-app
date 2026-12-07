import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/slider_summary_model.dart';

class HomeSlidersRemoteDataSource {
  HomeSlidersRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<SliderSummaryModel>> getSliders() async {
    final res = await _dio.get(Endpoints.homeSliders);
    return (unwrap(res) as List)
        .map((e) => SliderSummaryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
