import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/activity_log_entry.dart';

abstract class ActivityLogRepository {
  Future<Result<Paged<ActivityLogEntry>>> getActivityLog(ListParams params);
  Future<Result<ActivityLogDetail>> getActivityLogEntry(int id);

  /// Deletes every entry; returns how many were deleted.
  Future<Result<int>> clearActivityLog();
}
