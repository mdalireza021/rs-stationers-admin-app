import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/city.dart';
import '../entities/district_summary.dart';

abstract class DirectoryRepository {
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params);

  /// Published districts only, for address forms.
  Future<Result<List<DistrictSummary>>> getPublishedDistricts();

  /// Published cities of [districtId] only, for address forms.
  Future<Result<List<City>>> getPublishedCities(int districtId);
}
