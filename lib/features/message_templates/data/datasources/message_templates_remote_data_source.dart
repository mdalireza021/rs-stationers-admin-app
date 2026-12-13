import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/message_template_summary_model.dart';

class MessageTemplatesRemoteDataSource {
  MessageTemplatesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<MessageTemplateSummaryModel>> getTemplates() async {
    final res = await _dio.get(Endpoints.messageTemplates);
    return (unwrap(res) as List)
        .map(
          (e) =>
              MessageTemplateSummaryModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }
}
