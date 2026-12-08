import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/manufacturer_detail.dart';
import '../../domain/entities/manufacturer_summary.dart';
import '../../domain/repositories/manufacturers_repository.dart';
import '../datasources/manufacturers_remote_data_source.dart';

class ManufacturersRepositoryImpl implements ManufacturersRepository {
  ManufacturersRepositoryImpl(this._remote);
  final ManufacturersRemoteDataSource _remote;

  @override
  Future<Result<List<ManufacturerSummary>>> getManufacturers() =>
      guard(() => _remote.getManufacturers());

  @override
  Future<Result<ManufacturerDetail>> getManufacturer(int id) =>
      guard(() => _remote.getManufacturer(id));

  @override
  Future<Result<ManufacturerDetail>> saveManufacturer(
    int? id,
    ManufacturerInput input,
  ) => guard(() => _remote.saveManufacturer(id, input));

  @override
  Future<Result<void>> deleteManufacturer(int id) =>
      guard(() => _remote.deleteManufacturer(id));
}
