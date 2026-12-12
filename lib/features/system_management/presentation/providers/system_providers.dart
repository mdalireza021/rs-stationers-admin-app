import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/providers.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/bucket_transfer.dart';
import '../../data/datasources/dump_picker.dart';
import '../../data/datasources/system_remote_data_source.dart';
import '../../data/repositories/system_repository_impl.dart';
import '../../domain/entities/system_application.dart';
import '../../domain/entities/system_job.dart';
import '../../domain/repositories/system_repository.dart';

final systemRepositoryProvider = Provider<SystemRepository>(
  (ref) => SystemRepositoryImpl(SystemRemoteDataSource(ref.watch(dioProvider))),
);

/// Overridden in tests.
final bucketTransferProvider = Provider<BucketTransfer>(
  (ref) => BucketTransfer(),
);

/// Overridden in tests.
final dumpPickerProvider = Provider<DumpPicker>(
  (ref) => const FileDumpPicker(),
);

/// One key per user action; reuse it when retrying the same action after a
/// timeout, so the server returns the first job instead of starting another.
String newIdempotencyKey() => const Uuid().v4();

final systemOverviewProvider = FutureProvider.autoDispose<SystemOverview>(
  (ref) async =>
      (await ref.watch(systemRepositoryProvider).overview()).getOrThrow(),
);

final appStatusProvider = FutureProvider.autoDispose<AppStatus>(
  (ref) async =>
      (await ref.watch(systemRepositoryProvider).appStatus()).getOrThrow(),
);

final appHealthProvider = FutureProvider.autoDispose<AppHealth>(
  (ref) async =>
      (await ref.watch(systemRepositoryProvider).health()).getOrThrow(),
);

// Lists

const jobTypeFilter = 'type';
const jobStatusFilter = 'status';

class JobsController extends PagedController<SystemJob> {
  @override
  Future<Paged<SystemJob>> fetch(ListParams params) async {
    final type = params.extra[jobTypeFilter] as String?;
    final status = params.extra[jobStatusFilter] as String?;
    return (await ref
            .read(systemRepositoryProvider)
            .jobs(
              params,
              type: type == null ? null : JobType.fromApi(type),
              status: status == null ? null : JobStatus.fromApi(status),
            ))
        .getOrThrow();
  }
}

final jobsControllerProvider =
    AsyncNotifierProvider<JobsController, PagedState<SystemJob>>(
      JobsController.new,
    );

class BackupsController extends PagedController<DbBackup> {
  @override
  Future<Paged<DbBackup>> fetch(ListParams params) async =>
      (await ref.read(systemRepositoryProvider).backups(params)).getOrThrow();
}

final backupsControllerProvider =
    AsyncNotifierProvider<BackupsController, PagedState<DbBackup>>(
      BackupsController.new,
    );

class RecoveryPointsController extends PagedController<RecoveryPoint> {
  @override
  Future<Paged<RecoveryPoint>> fetch(ListParams params) async =>
      (await ref.read(systemRepositoryProvider).recoveryPoints(params))
          .getOrThrow();
}

final recoveryPointsControllerProvider =
    AsyncNotifierProvider<RecoveryPointsController, PagedState<RecoveryPoint>>(
      RecoveryPointsController.new,
    );

class DeploymentsController extends PagedController<Deployment> {
  @override
  Future<Paged<Deployment>> fetch(ListParams params) async =>
      (await ref.read(systemRepositoryProvider).deployments(params))
          .getOrThrow();
}

final deploymentsControllerProvider =
    AsyncNotifierProvider<DeploymentsController, PagedState<Deployment>>(
      DeploymentsController.new,
    );

/// After a change: every list that could show it.
void invalidateSystem(WidgetRef ref) {
  ref.invalidate(systemOverviewProvider);
  ref.invalidate(jobsControllerProvider);
  ref.invalidate(backupsControllerProvider);
  ref.invalidate(recoveryPointsControllerProvider);
  ref.invalidate(deploymentsControllerProvider);
  ref.invalidate(appStatusProvider);
}

// Job polling

/// Which route reports on a job: the job history, the backup's status, or
/// the restore (needs the restore permission).
enum JobSource { job, backup, restore }

typedef JobTarget = ({JobSource source, int id});

/// How often an open job is asked about. Replaced in tests.
class JobPollTiming {
  const JobPollTiming({
    this.fast = const Duration(seconds: 4),
    this.slow = const Duration(seconds: 15),
    this.slowAfter = const Duration(minutes: 1),
    this.giveUpAfter = const Duration(minutes: 30),
  });
  final Duration fast;
  final Duration slow;

  /// After this long, ask less often.
  final Duration slowAfter;

  /// The UI stops following the job; it stays in the job history.
  final Duration giveUpAfter;

  Duration delayAfter(Duration elapsed) => elapsed < slowAfter ? fast : slow;
}

final jobPollTimingProvider = Provider((ref) => const JobPollTiming());

/// Follows a job until it is `COMPLETED`, `FAILED` or `CANCELLED`, or until
/// the polling window ends (then the last state stays). A failed poll is
/// shown as an error; the screen offers Retry (invalidate to start again).
final jobProvider = StreamProvider.autoDispose.family<SystemJob, JobTarget>((
  ref,
  target,
) async* {
  final repo = ref.watch(systemRepositoryProvider);
  final timing = ref.watch(jobPollTimingProvider);
  final clock = Stopwatch()..start();
  while (true) {
    final job = switch (target.source) {
      JobSource.job => (await repo.job(target.id)).getOrThrow(),
      JobSource.backup => (await repo.backupStatus(target.id)).getOrThrow().job,
      JobSource.restore => (await repo.restoreJob(target.id)).getOrThrow(),
    };
    yield job;
    if (job.status.isFinal || clock.elapsed >= timing.giveUpAfter) return;
    await Future<void>.delayed(timing.delayAfter(clock.elapsed));
  }
});
