import '../../../../core/result.dart';
import '../entities/manufacturer_detail.dart';
import '../entities/manufacturer_summary.dart';

abstract class ManufacturersRepository {
  Future<Result<List<ManufacturerSummary>>> getManufacturers();
  Future<Result<ManufacturerDetail>> getManufacturer(int id);

  /// Creates the brand, or replaces brand [id] when given.
  Future<Result<ManufacturerDetail>> saveManufacturer(
    int? id,
    ManufacturerInput input,
  );
  Future<Result<void>> deleteManufacturer(int id);
}
