import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../entities/city.dart';
import '../entities/directory_import_result.dart';
import '../entities/district_detail.dart';
import '../entities/place_input.dart';
import '../repositories/directory_repository.dart';

class GetDistrictUseCase implements UseCase<DistrictDetail, int> {
  GetDistrictUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<DistrictDetail>> call(int id) => _repo.getDistrict(id);
}

class SaveDistrictParams {
  const SaveDistrictParams(this.input, {this.id});

  /// Null creates a new district.
  final int? id;
  final PlaceInput input;
}

class SaveDistrictUseCase
    implements UseCase<DistrictDetail, SaveDistrictParams> {
  SaveDistrictUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<DistrictDetail>> call(SaveDistrictParams p) =>
      _repo.saveDistrict(p.id, p.input);
}

class DeleteDistrictUseCase implements UseCase<void, int> {
  DeleteDistrictUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.deleteDistrict(id);
}

class GetCityUseCase implements UseCase<City, int> {
  GetCityUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<City>> call(int id) => _repo.getCity(id);
}

class SaveCityParams {
  const SaveCityParams({
    required this.districtId,
    required this.input,
    this.cityId,
  });

  final int districtId;

  /// Null creates a new city in [districtId].
  final int? cityId;
  final PlaceInput input;
}

class SaveCityUseCase implements UseCase<City, SaveCityParams> {
  SaveCityUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<City>> call(SaveCityParams p) => _repo.saveCity(
    districtId: p.districtId,
    cityId: p.cityId,
    input: p.input,
  );
}

class DeleteCityUseCase implements UseCase<void, int> {
  DeleteCityUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.deleteCity(id);
}

class ImportDirectoryParams {
  const ImportDirectoryParams(
    this.file, {
    required this.dryRun,
    this.onProgress,
  });

  final PickedFile file;

  /// Preview only: nothing is saved.
  final bool dryRun;
  final ProgressListener? onProgress;
}

class ImportDirectoryUseCase
    implements UseCase<DirectoryImportResult, ImportDirectoryParams> {
  ImportDirectoryUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<DirectoryImportResult>> call(ImportDirectoryParams p) =>
      _repo.importCsv(p.file, dryRun: p.dryRun, onProgress: p.onProgress);
}

class ExportDirectoryUseCase
    implements UseCase<ExportedFile, ProgressListener?> {
  ExportDirectoryUseCase(this._repo);
  final DirectoryRepository _repo;

  @override
  Future<Result<ExportedFile>> call(ProgressListener? onProgress) =>
      _repo.exportCsv(onProgress: onProgress);
}
