import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/activity_log_entry.dart';
import '../../domain/repositories/activity_log_repository.dart';
import '../datasources/activity_log_remote_data_source.dart';

class ActivityLogRepositoryImpl implements ActivityLogRepository {
  ActivityLogRepositoryImpl(this._remote);
  final ActivityLogRemoteDataSource _remote;

  @override
  Future<Result<Paged<ActivityLogEntry>>> getActivityLog(ListParams params) =>
      guard(() => _remote.getActivityLog(params));

  @override
  Future<Result<ActivityLogDetail>> getActivityLogEntry(int id) =>
      guard(() => _remote.getActivityLogEntry(id));

  @override
  Future<Result<int>> clearActivityLog() => guard(_remote.clear);
}
