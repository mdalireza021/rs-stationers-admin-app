import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/district_summary.dart';

abstract class DirectoryRepository {
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params);
}
