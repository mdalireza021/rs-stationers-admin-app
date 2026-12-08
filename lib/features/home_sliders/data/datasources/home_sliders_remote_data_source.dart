import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../domain/entities/slider_detail.dart';
import '../models/slider_detail_model.dart';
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

  Future<SliderDetail> getSlider(int id) async => sliderDetailFromJson(
    unwrap(await _dio.get(Endpoints.homeSlider(id))) as Map<String, dynamic>,
  );

  Future<SliderDetail> saveSlider(int? id, SliderInput input) async {
    final body = sliderInputToJson(input);
    final res = id == null
        ? await _dio.post(Endpoints.homeSliders, data: body)
        : await _dio.put(Endpoints.homeSlider(id), data: body);
    return sliderDetailFromJson(unwrap(res) as Map<String, dynamic>);
  }

  Future<void> deleteSlider(int id) async =>
      unwrap(await _dio.delete(Endpoints.homeSlider(id)));
}
