import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../models/topic_summary_model.dart';

class TopicsRemoteDataSource {
  TopicsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<TopicSummaryModel>> getTopics(ListParams params) async {
    final res = await _dio.get(
      Endpoints.topics,
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      TopicSummaryModel.fromJson,
    );
  }
}
