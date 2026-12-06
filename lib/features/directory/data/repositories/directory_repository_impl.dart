import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/district_summary.dart';
import '../../domain/repositories/directory_repository.dart';
import '../datasources/directory_remote_data_source.dart';

class DirectoryRepositoryImpl implements DirectoryRepository {
  DirectoryRepositoryImpl(this._remote);
  final DirectoryRemoteDataSource _remote;

  @override
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params) =>
      guard(() => _remote.getDistricts(params));
}
