import '../../../../core/result.dart';
import '../entities/system_info.dart';
import '../repositories/maintenance_repository.dart';

class GetSystemInfoUseCase implements UseCase<SystemInfo, NoParams> {
  GetSystemInfoUseCase(this._repo);
  final MaintenanceRepository _repo;

  @override
  Future<Result<SystemInfo>> call(NoParams params) => _repo.getSystemInfo();
}
