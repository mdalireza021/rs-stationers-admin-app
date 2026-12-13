import '../../../../core/result.dart';
import '../entities/manufacturer_summary.dart';
import '../repositories/manufacturers_repository.dart';

class GetManufacturersUseCase
    implements UseCase<List<ManufacturerSummary>, NoParams> {
  GetManufacturersUseCase(this._repo);
  final ManufacturersRepository _repo;

  @override
  Future<Result<List<ManufacturerSummary>>> call(NoParams params) =>
      _repo.getManufacturers();
}
