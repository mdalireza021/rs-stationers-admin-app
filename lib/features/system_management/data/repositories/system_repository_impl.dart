import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/system_application.dart';
import '../../domain/entities/system_job.dart';
import '../../domain/entities/system_restore.dart';
import '../../domain/repositories/system_repository.dart';
import '../datasources/system_remote_data_source.dart';

class SystemRepositoryImpl implements SystemRepository {
  SystemRepositoryImpl(this._remote);
  final SystemRemoteDataSource _remote;

  @override
  Future<Result<SystemOverview>> overview() => guard(_remote.overview);

  @override
  Future<Result<Paged<SystemJob>>> jobs(
    ListParams params, {
    JobType? type,
    JobStatus? status,
  }) => guard(() => _remote.jobs(params, type: type, status: status));

  @override
  Future<Result<SystemJob>> job(int id) => guard(() => _remote.job(id));

  @override
  Future<Result<Paged<DbBackup>>> backups(ListParams params) =>
      guard(() => _remote.backups(params));

  @override
  Future<Result<DbBackup>> backup(int id) => guard(() => _remote.backup(id));

  @override
  Future<Result<SystemJob>> startBackup({
    String? note,
    required String idempotencyKey,
  }) => guard(() => _remote.startBackup(note, idempotencyKey));

  @override
  Future<Result<BackupProgress>> backupStatus(int id) =>
      guard(() => _remote.backupStatus(id));

  @override
  Future<Result<DownloadTicket>> downloadTicket(int id) =>
      guard(() => _remote.downloadTicket(id));

  @override
  Future<Result<void>> deleteBackup(int id, {required int confirm}) =>
      guard(() => _remote.deleteBackup(id, confirm));

  @override
  Future<Result<UploadTicket>> uploadTicket(UploadDraft draft) =>
      guard(() => _remote.uploadTicket(draft));

  @override
  Future<Result<Paged<RecoveryPoint>>> recoveryPoints(ListParams params) =>
      guard(() => _remote.recoveryPoints(params));

  @override
  Future<Result<SystemJob>> createRecoveryPoint({
    String? label,
    required String idempotencyKey,
  }) => guard(() => _remote.createRecoveryPoint(label, idempotencyKey));

  @override
  Future<Result<SystemJob>> deleteRecoveryPoint(
    String id, {
    required String confirm,
    required String idempotencyKey,
  }) => guard(() => _remote.deleteRecoveryPoint(id, confirm, idempotencyKey));

  @override
  Future<Result<RestorePreview>> validateRestore(RestoreSource source) =>
      guard(() => _remote.validateRestore(source));

  @override
  Future<Result<SystemJob>> startRestore(
    RestoreSource source, {
    required String confirmation,
    required String password,
    required String idempotencyKey,
  }) => guard(
    () => _remote.startRestore(source, confirmation, password, idempotencyKey),
  );

  @override
  Future<Result<SystemJob>> restoreJob(int id) =>
      guard(() => _remote.restoreJob(id));

  @override
  Future<Result<AppStatus>> appStatus() => guard(_remote.appStatus);

  @override
  Future<Result<Paged<Deployment>>> deployments(ListParams params) =>
      guard(() => _remote.deployments(params));

  @override
  Future<Result<AppHealth>> health() => guard(_remote.health);

  @override
  Future<Result<SystemJob>> redeploy({
    required String confirmation,
    required String idempotencyKey,
  }) => guard(() => _remote.redeploy(confirmation, idempotencyKey));
}
