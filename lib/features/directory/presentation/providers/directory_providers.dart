import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/directory_remote_data_source.dart';
import '../../data/repositories/directory_repository_impl.dart';
import '../../domain/entities/city.dart';
import '../../domain/entities/district_detail.dart';
import '../../domain/entities/district_summary.dart';
import '../../domain/repositories/directory_repository.dart';
import '../../domain/usecases/directory_use_cases.dart';
import '../../domain/usecases/get_districts.dart';

final directoryRepositoryProvider = Provider<DirectoryRepository>(
  (ref) => DirectoryRepositoryImpl(
    DirectoryRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getDistrictsUseCaseProvider = Provider(
  (ref) => GetDistrictsUseCase(ref.watch(directoryRepositoryProvider)),
);

final getDistrictUseCaseProvider = Provider(
  (ref) => GetDistrictUseCase(ref.watch(directoryRepositoryProvider)),
);
final saveDistrictUseCaseProvider = Provider(
  (ref) => SaveDistrictUseCase(ref.watch(directoryRepositoryProvider)),
);
final deleteDistrictUseCaseProvider = Provider(
  (ref) => DeleteDistrictUseCase(ref.watch(directoryRepositoryProvider)),
);
final getCityUseCaseProvider = Provider(
  (ref) => GetCityUseCase(ref.watch(directoryRepositoryProvider)),
);
final saveCityUseCaseProvider = Provider(
  (ref) => SaveCityUseCase(ref.watch(directoryRepositoryProvider)),
);
final deleteCityUseCaseProvider = Provider(
  (ref) => DeleteCityUseCase(ref.watch(directoryRepositoryProvider)),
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

/// A district with every city of it, for the district screen.
final districtDetailProvider = FutureProvider.autoDispose
    .family<DistrictDetail, int>(
      (ref, id) async =>
          (await ref.watch(getDistrictUseCaseProvider)(id)).getOrThrow(),
    );

/// Refreshes everything that shows districts or cities after a change:
/// the admin list (search and filters kept), the district screen and the address-form pickers.
void invalidateDirectory(WidgetRef ref, {int? districtId}) {
  // Reload in place, keeping the search and filters of the list.
  if (ref.exists(directoryControllerProvider)) {
    ref.read(directoryControllerProvider.notifier).reload();
  }
  ref.invalidate(publishedDistrictsProvider);
  if (districtId != null) {
    ref.invalidate(districtDetailProvider(districtId));
    ref.invalidate(publishedCitiesProvider(districtId));
  }
}
