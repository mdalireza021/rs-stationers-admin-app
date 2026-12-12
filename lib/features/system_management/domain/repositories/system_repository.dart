import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/system_application.dart';
import '../entities/system_job.dart';
import '../entities/system_restore.dart';

abstract class SystemRepository {
  Future<Result<SystemOverview>> overview();

  Future<Result<Paged<SystemJob>>> jobs(
    ListParams params, {
    JobType? type,
    JobStatus? status,
  });
  Future<Result<SystemJob>> job(int id);

  // Backups
  Future<Result<Paged<DbBackup>>> backups(ListParams params);
  Future<Result<DbBackup>> backup(int id);
  Future<Result<SystemJob>> startBackup({
    String? note,
    required String idempotencyKey,
  });
  Future<Result<BackupProgress>> backupStatus(int id);
  Future<Result<DownloadTicket>> downloadTicket(int id);
  Future<Result<void>> deleteBackup(int id, {required int confirm});

  // Uploading a dump to restore it
  Future<Result<UploadTicket>> uploadTicket(UploadDraft draft);

  // Recovery points
  Future<Result<Paged<RecoveryPoint>>> recoveryPoints(ListParams params);
  Future<Result<SystemJob>> createRecoveryPoint({
    String? label,
    required String idempotencyKey,
  });
  Future<Result<SystemJob>> deleteRecoveryPoint(
    String id, {
    required String confirm,
    required String idempotencyKey,
  });

  // Restore
  Future<Result<RestorePreview>> validateRestore(RestoreSource source);
  Future<Result<SystemJob>> startRestore(
    RestoreSource source, {
    required String confirmation,
    required String password,
    required String idempotencyKey,
  });
  Future<Result<SystemJob>> restoreJob(int id);

  // Application
  Future<Result<AppStatus>> appStatus();
  Future<Result<Paged<Deployment>>> deployments(ListParams params);
  Future<Result<AppHealth>> health();
  Future<Result<SystemJob>> redeploy({
    required String confirmation,
    required String idempotencyKey,
  });
}
