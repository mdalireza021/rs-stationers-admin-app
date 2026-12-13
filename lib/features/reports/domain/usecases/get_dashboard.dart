import '../../../../core/result.dart';
import '../entities/dashboard.dart';
import '../repositories/reports_repository.dart';

class GetDashboardUseCase implements UseCase<Dashboard, NoParams> {
  GetDashboardUseCase(this._repo);
  final ReportsRepository _repo;

  @override
  Future<Result<Dashboard>> call(NoParams params) => _repo.getDashboard();
}
