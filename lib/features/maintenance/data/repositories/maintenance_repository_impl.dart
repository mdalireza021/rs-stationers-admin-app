import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/system_info.dart';
import '../../domain/repositories/maintenance_repository.dart';
import '../datasources/maintenance_remote_data_source.dart';

class MaintenanceRepositoryImpl implements MaintenanceRepository {
  MaintenanceRepositoryImpl(this._remote);
  final MaintenanceRemoteDataSource _remote;

  @override
  Future<Result<SystemInfo>> getSystemInfo() =>
      guard(() => _remote.getSystemInfo());
}
