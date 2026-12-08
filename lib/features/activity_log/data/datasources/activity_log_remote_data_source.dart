import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../models/activity_log_entry_model.dart';

class ActivityLogRemoteDataSource {
  ActivityLogRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<ActivityLogEntryModel>> getActivityLog(ListParams params) async {
    final res = await _dio.get(
      Endpoints.activityLog,
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      ActivityLogEntryModel.fromJson,
    );
  }
}
