import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/directory_remote_data_source.dart';
import '../../data/repositories/directory_repository_impl.dart';
import '../../domain/entities/city.dart';
import '../../domain/entities/district_summary.dart';
import '../../domain/repositories/directory_repository.dart';
import '../../domain/usecases/get_districts.dart';

final directoryRepositoryProvider = Provider<DirectoryRepository>(
  (ref) => DirectoryRepositoryImpl(
    DirectoryRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getDistrictsUseCaseProvider = Provider(
  (ref) => GetDistrictsUseCase(ref.watch(directoryRepositoryProvider)),
);

class DirectoryController extends PagedController<DistrictSummary> {
  @override
  Future<Paged<DistrictSummary>> fetch(ListParams params) async =>
      (await ref.read(getDistrictsUseCaseProvider)(params)).getOrThrow();
}

final directoryControllerProvider =
    AsyncNotifierProvider<DirectoryController, PagedState<DistrictSummary>>(
      DirectoryController.new,
    );

/// Published districts, for the district picker of address forms.
final publishedDistrictsProvider =
    FutureProvider.autoDispose<List<DistrictSummary>>(
      (ref) async =>
          (await ref.watch(directoryRepositoryProvider).getPublishedDistricts())
              .getOrThrow(),
    );

/// Published cities of a district, for the city picker of address forms.
final publishedCitiesProvider = FutureProvider.autoDispose
    .family<List<City>, int>(
      (ref, districtId) async =>
          (await ref
                  .watch(directoryRepositoryProvider)
                  .getPublishedCities(districtId))
              .getOrThrow(),
    );
