import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/dashboard.dart';
import '../../domain/repositories/reports_repository.dart';
import '../datasources/reports_remote_data_source.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl(this._remote);
  final ReportsRemoteDataSource _remote;

  @override
  Future<Result<Dashboard>> getDashboard() => guard(_remote.getDashboard);
}
