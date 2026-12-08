import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../domain/entities/city.dart';
import '../../domain/entities/directory_import_result.dart';
import '../../domain/entities/district_detail.dart';
import '../../domain/entities/district_summary.dart';
import '../../domain/entities/place_input.dart';
import '../../domain/repositories/directory_repository.dart';
import '../datasources/directory_remote_data_source.dart';

class DirectoryRepositoryImpl implements DirectoryRepository {
  DirectoryRepositoryImpl(this._remote);
  final DirectoryRemoteDataSource _remote;

  @override
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params) =>
      guard(() => _remote.getDistricts(params));

  @override
  Future<Result<List<DistrictSummary>>> getPublishedDistricts() => guard(
    () async => [
      for (final d in await _remote.getAllDistricts())
        if (d.published) d,
    ],
  );

  @override
  Future<Result<List<City>>> getPublishedCities(int districtId) => guard(
    () async => [
      for (final c in await _remote.getCities(districtId))
        if (c.published) c,
    ],
  );

  @override
  Future<Result<DistrictDetail>> getDistrict(int districtId) =>
      guard(() => _remote.getDistrict(districtId));

  @override
  Future<Result<DistrictDetail>> saveDistrict(
    int? districtId,
    PlaceInput input,
  ) => guard(() => _remote.saveDistrict(districtId, input));

  @override
  Future<Result<void>> deleteDistrict(int districtId) =>
      guard(() => _remote.deleteDistrict(districtId));

  @override
  Future<Result<City>> getCity(int cityId) =>
      guard(() => _remote.getCity(cityId));

  @override
  Future<Result<City>> saveCity({
    required int districtId,
    int? cityId,
    required PlaceInput input,
  }) => guard(
    () => cityId == null
        ? _remote.createCity(districtId, input)
        : _remote.updateCity(cityId, input),
  );

  @override
  Future<Result<void>> deleteCity(int cityId) =>
      guard(() => _remote.deleteCity(cityId));

  @override
  Future<Result<DirectoryImportResult>> importCsv(
    PickedFile file, {
    required bool dryRun,
    ProgressListener? onProgress,
  }) => guard(
    () => _remote.importCsv(file, dryRun: dryRun, onProgress: onProgress),
  );

  @override
  Future<Result<ExportedFile>> exportCsv({ProgressListener? onProgress}) =>
      guard(() => _remote.exportCsv(onProgress: onProgress));
}
