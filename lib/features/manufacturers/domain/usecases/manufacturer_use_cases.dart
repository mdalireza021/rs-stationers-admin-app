import '../../../../core/result.dart';
import '../entities/manufacturer_detail.dart';
import '../repositories/manufacturers_repository.dart';

class GetManufacturerUseCase implements UseCase<ManufacturerDetail, int> {
  GetManufacturerUseCase(this._repo);
  final ManufacturersRepository _repo;

  @override
  Future<Result<ManufacturerDetail>> call(int id) => _repo.getManufacturer(id);
}

class SaveManufacturerParams {
  const SaveManufacturerParams(this.input, {this.id});

  /// Null creates a new brand.
  final int? id;
  final ManufacturerInput input;
}

class SaveManufacturerUseCase
    implements UseCase<ManufacturerDetail, SaveManufacturerParams> {
  SaveManufacturerUseCase(this._repo);
  final ManufacturersRepository _repo;

  @override
  Future<Result<ManufacturerDetail>> call(SaveManufacturerParams p) =>
      _repo.saveManufacturer(p.id, p.input);
}

class DeleteManufacturerUseCase implements UseCase<void, int> {
  DeleteManufacturerUseCase(this._repo);
  final ManufacturersRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.deleteManufacturer(id);
}
