import '../../../../core/result.dart';
import '../entities/system_info.dart';

abstract class MaintenanceRepository {
  Future<Result<SystemInfo>> getSystemInfo();
}
