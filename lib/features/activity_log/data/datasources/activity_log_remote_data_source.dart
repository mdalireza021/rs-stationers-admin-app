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

  Future<ActivityLogDetailModel> getActivityLogEntry(int id) async {
    final res = await _dio.get(Endpoints.activityLogEntry(id));
    return ActivityLogDetailModel.fromJson(unwrap(res) as Map<String, dynamic>);
  }

  Future<int> clear() async {
    final res = await _dio.delete(Endpoints.activityLog);
    return ((unwrap(res) as Map<String, dynamic>)['deletedCount'] as num)
        .toInt();
  }
}
