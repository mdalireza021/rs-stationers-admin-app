import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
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

final activityLogControllerProvider =
    AsyncNotifierProvider<ActivityLogController, PagedState<ActivityLogEntry>>(
      ActivityLogController.new,
    );
