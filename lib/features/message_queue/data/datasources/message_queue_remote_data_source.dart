import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../models/queued_email_model.dart';

class MessageQueueRemoteDataSource {
  MessageQueueRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<QueuedEmailModel>> getEmails(ListParams params) async {
    final res = await _dio.get(
      Endpoints.emails,
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      QueuedEmailModel.fromJson,
    );
  }
}
