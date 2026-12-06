import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/activity_log_entry.dart';
import '../repositories/activity_log_repository.dart';

class GetActivityLogUseCase
    implements UseCase<Paged<ActivityLogEntry>, ListParams> {
  GetActivityLogUseCase(this._repo);
  final ActivityLogRepository _repo;

  @override
  Future<Result<Paged<ActivityLogEntry>>> call(ListParams params) =>
      _repo.getActivityLog(params);
}
