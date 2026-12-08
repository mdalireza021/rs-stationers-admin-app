import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/city.dart';
import '../../domain/entities/district_summary.dart';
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
}
