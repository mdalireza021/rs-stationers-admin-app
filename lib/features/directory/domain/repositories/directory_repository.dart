import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../entities/city.dart';
import '../entities/directory_import_result.dart';
import '../entities/district_detail.dart';
import '../entities/district_summary.dart';
import '../entities/place_input.dart';

abstract class DirectoryRepository {
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params);

  /// Published districts only, for address forms.
  Future<Result<List<DistrictSummary>>> getPublishedDistricts();

  /// Published cities of [districtId] only, for address forms.
  Future<Result<List<City>>> getPublishedCities(int districtId);

  /// A district with every city of it, published or not.
  Future<Result<DistrictDetail>> getDistrict(int districtId);

  /// Creates a district ([districtId] null) or replaces one.
  Future<Result<DistrictDetail>> saveDistrict(
    int? districtId,
    PlaceInput input,
  );

  /// Only an unpublished, unused district without cities can be deleted.
  Future<Result<void>> deleteDistrict(int districtId);

  Future<Result<City>> getCity(int cityId);

  /// Creates a city in [districtId] ([cityId] null) or replaces [cityId].
  Future<Result<City>> saveCity({
    required int districtId,
    int? cityId,
    required PlaceInput input,
  });

  /// Only an unpublished, unused city can be deleted.
  Future<Result<void>> deleteCity(int cityId);

  /// Adds the districts and areas of a `District,Area` CSV. Existing places
  /// are skipped; with [dryRun] nothing is saved.
  Future<Result<DirectoryImportResult>> importCsv(
    PickedFile file, {
    required bool dryRun,
    ProgressListener? onProgress,
  });

  /// Every district and area as a `District,Area` CSV.
  Future<Result<ExportedFile>> exportCsv({ProgressListener? onProgress});
}
