import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/activity_log_remote_data_source.dart';
import '../../data/repositories/activity_log_repository_impl.dart';
import '../../domain/entities/activity_log_entry.dart';
import '../../domain/repositories/activity_log_repository.dart';
import '../../domain/usecases/get_activity_log.dart';

final activityLogRepositoryProvider = Provider<ActivityLogRepository>(
  (ref) => ActivityLogRepositoryImpl(
    ActivityLogRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getActivityLogUseCaseProvider = Provider(
  (ref) => GetActivityLogUseCase(ref.watch(activityLogRepositoryProvider)),
);

class ActivityLogController extends PagedController<ActivityLogEntry> {
  @override
  Future<Paged<ActivityLogEntry>> fetch(ListParams params) async =>
      (await ref.read(getActivityLogUseCaseProvider)(params)).getOrThrow();
}

final getActivityLogEntryUseCaseProvider = Provider(
  (ref) => GetActivityLogEntryUseCase(ref.watch(activityLogRepositoryProvider)),
);

final clearActivityLogUseCaseProvider = Provider(
  (ref) => ClearActivityLogUseCase(ref.watch(activityLogRepositoryProvider)),
);

final activityLogEntryProvider = FutureProvider.autoDispose
    .family<ActivityLogDetail, int>(
      (ref, id) async =>
          (await ref.watch(getActivityLogEntryUseCaseProvider)(id))
              .getOrThrow(),
    );

final activityLogControllerProvider =
    AsyncNotifierProvider<ActivityLogController, PagedState<ActivityLogEntry>>(
      ActivityLogController.new,
    );

/// Deletes every entry, then reloads the list (the clearing is itself logged,
/// so one entry remains). The result carries how many were deleted.
Future<Result<int>> clearActivityLog(WidgetRef ref) async {
  final r = await ref.read(clearActivityLogUseCaseProvider)(const NoParams());
  if (r is Ok<int>) {
    await ref.read(activityLogControllerProvider.notifier).refresh();
  }
  return r;
}
