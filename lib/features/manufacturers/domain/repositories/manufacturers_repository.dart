import '../../../../core/result.dart';
import '../entities/manufacturer_summary.dart';

abstract class ManufacturersRepository {
  Future<Result<List<ManufacturerSummary>>> getManufacturers();
}
