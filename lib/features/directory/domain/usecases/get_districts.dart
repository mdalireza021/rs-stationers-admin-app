import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/district_summary.dart';
import '../repositories/directory_repository.dart';

class GetDistrictsUseCase
    implements UseCase<Paged<DistrictSummary>, ListParams> {
  GetDistrictsUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<Paged<DistrictSummary>>> call(ListParams params) =>
      _repo.getDistricts(params);
}
