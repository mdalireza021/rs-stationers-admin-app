import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/files_providers.dart';
import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/directory_remote_data_source.dart';
import '../../data/repositories/directory_repository_impl.dart';
import '../../domain/entities/city.dart';
import '../../domain/entities/directory_import_result.dart';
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

final importDirectoryUseCaseProvider = Provider(
  (ref) => ImportDirectoryUseCase(ref.watch(directoryRepositoryProvider)),
);
final exportDirectoryUseCaseProvider = Provider(
  (ref) => ExportDirectoryUseCase(ref.watch(directoryRepositoryProvider)),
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

enum ImportPhase {
  /// No file yet.
  pick,

  /// Dry run in flight.
  checking,

  /// Dry-run counts shown, waiting for the admin to confirm.
  preview,

  /// Real import in flight.
  importing,

  /// Imported; [DirectoryImportState.result] holds what was added.
  done,

  /// The last step failed; [DirectoryImportState.failure] says why.
  failed,
}

class DirectoryImportState {
  const DirectoryImportState({
    this.phase = ImportPhase.pick,
    this.file,
    this.preview,
    this.result,
    this.failure,
    this.progress,
  });

  final ImportPhase phase;

  /// The chosen CSV, kept in memory until the import is done.
  final PickedFile? file;

  /// What the dry run says would be added.
  final DirectoryImportResult? preview;

  /// What the import added.
  final DirectoryImportResult? result;
  final Failure? failure;

  /// Upload progress 0..1, null when unknown.
  final double? progress;

  bool get busy =>
      phase == ImportPhase.checking || phase == ImportPhase.importing;
}

/// Pick a CSV, dry-run it, then import it on confirm.
class DirectoryImportController
    extends AutoDisposeNotifier<DirectoryImportState> {
  @override
  DirectoryImportState build() => const DirectoryImportState();

  /// Opens the file picker and dry-runs the chosen file.
  Future<void> pick() async {
    if (state.busy) return;
    final PickedFile? file;
    try {
      file = await ref
          .read(filePickerServiceProvider)
          .pick(FileRule.directoryCsv);
    } on Failure catch (f) {
      state = DirectoryImportState(phase: ImportPhase.failed, failure: f);
      return;
    }
    if (file == null) return; // cancelled: keep what was shown
    state = DirectoryImportState(file: file);
    await check();
  }

  /// Dry-runs the chosen file again.
  Future<void> check() => _run(dryRun: true);

  /// Imports the chosen file for real.
  Future<void> confirm() => _run(dryRun: false);

  void reset() => state = const DirectoryImportState();

  Future<void> _run({required bool dryRun}) async {
    final file = state.file;
    if (file == null || state.busy) return;
    state = DirectoryImportState(
      phase: dryRun ? ImportPhase.checking : ImportPhase.importing,
      file: file,
      preview: dryRun ? null : state.preview,
    );
    final r = await ref.read(importDirectoryUseCaseProvider)(
      ImportDirectoryParams(
        file,
        dryRun: dryRun,
        onProgress: (p) {
          if (state.busy) {
            state = DirectoryImportState(
              phase: state.phase,
              file: file,
              preview: state.preview,
              progress: p,
            );
          }
        },
      ),
    );
    state = switch (r) {
      Ok(:final value) when dryRun => DirectoryImportState(
        phase: ImportPhase.preview,
        file: file,
        preview: value,
      ),
      // Done: drop the file from memory.
      Ok(:final value) => DirectoryImportState(
        phase: ImportPhase.done,
        result: value,
      ),
      Err(:final failure) => DirectoryImportState(
        phase: ImportPhase.failed,
        file: file,
        failure: failure,
      ),
    };
  }
}

final directoryImportControllerProvider =
    NotifierProvider.autoDispose<
      DirectoryImportController,
      DirectoryImportState
    >(DirectoryImportController.new);
