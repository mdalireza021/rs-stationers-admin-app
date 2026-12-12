import 'package:dio/dio.dart';

import '../../../../core/api/catalog.dart' show jsonInt, jsonList, jsonMap;
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/format.dart';
import '../../domain/entities/system_application.dart';
import '../../domain/entities/system_job.dart';
import '../../domain/entities/system_restore.dart';

SystemJob jobFromJson(Map<String, dynamic> j) => SystemJob(
  jobId: jsonInt(j['jobId'])!,
  type: JobType.fromApi(j['type'] as String?),
  status: JobStatus.fromApi(j['status'] as String?),
  backupId: jsonInt(j['backupId']),
  filename: j['filename'] as String?,
  sizeBytes: jsonInt(j['sizeBytes']),
  sha256: j['sha256'] as String?,
  sourceBranchId: j['sourceBranchId'] as String?,
  targetBranchId: j['targetBranchId'] as String?,
  pgVersion: j['pgVersion'] as String?,
  startedAt: parseDate(j['startedAt']),
  completedAt: parseDate(j['completedAt']),
  durationMs: jsonInt(j['durationMs']),
  initiatedBy: jsonInt(j['initiatedBy']),
  error: j['error'] as String?,
  workflowRunId: j['workflowRunId'] as String?,
  createdAt: parseDate(j['createdAt']),
  details: (j['details'] as Map?)?.cast<String, dynamic>() ?? const {},
);

DbBackup backupFromJson(Map<String, dynamic> j) => DbBackup(
  backupId: jsonInt(j['backupId'])!,
  origin: j['origin'] as String? ?? 'GENERATED',
  status: BackupStatus.fromApi(j['status'] as String?),
  filename: j['filename'] as String? ?? '',
  sizeBytes: jsonInt(j['sizeBytes']),
  sha256: j['sha256'] as String?,
  pgVersion: j['pgVersion'] as String?,
  sourceBranchId: j['sourceBranchId'] as String?,
  verified: j['verified'] as bool? ?? false,
  jobId: jsonInt(j['jobId']),
  createdBy: jsonInt(j['createdBy']),
  createdAt: parseDate(j['createdAt']),
  expiresAt: parseDate(j['expiresAt']),
);

RecoveryPoint recoveryPointFromJson(Map<String, dynamic> j) => RecoveryPoint(
  recoveryPointId: j['recoveryPointId'] as String,
  name: j['name'] as String? ?? '',
  sourceBranchId: j['sourceBranchId'] as String?,
  createdAt: parseDate(j['createdAt']),
  state: j['state'] as String? ?? '',
  isProtected: j['isProtected'] as bool? ?? false,
);

SignedRequest signedRequestFromJson(Map<String, dynamic> j) => SignedRequest(
  url: j['url'] as String,
  method: (j['method'] as String? ?? 'GET').toUpperCase(),
  headers: {
    for (final e in (j['headers'] as Map? ?? const {}).entries)
      e.key.toString(): e.value.toString(),
  },
  expiresAt: parseDate(j['expiresAt']),
);

RestorePreview previewFromJson(Map<String, dynamic> j) => RestorePreview(
  type: j['type'] as String? ?? '',
  source: j['source'] as String? ?? '',
  targetBranchId: j['targetBranchId'] as String? ?? '',
  recoveryTimestamp: parseDate(j['recoveryTimestamp']),
  consequences: [for (final c in j['consequences'] as List? ?? []) '$c'],
  confirmationPhrase: j['confirmationPhrase'] as String? ?? '',
  checks: jsonList(
    j['checks'],
    (c) => RestoreCheck(
      name: c['name'] as String? ?? '',
      result: CheckResult.fromApi(c['result'] as String?),
      detail: c['detail'] as String? ?? '',
    ),
  ),
  // Without an explicit true the restore stays off.
  restorable: j['restorable'] == true,
  backupId: jsonInt((j['backup'] as Map?)?['backupId']),
);

Deployment deploymentFromJson(Map<String, dynamic> j) => Deployment(
  deploymentId: jsonInt(j['deploymentId'])!,
  state: DeploymentState.fromApi(j['state'] as String?),
  jobId: jsonInt(j['jobId']),
  triggeredBy: jsonInt(j['triggeredBy']),
  triggeredAt: parseDate(j['triggeredAt']),
  branch: j['branch'] as String?,
  vercelDeploymentId: j['vercelDeploymentId'] as String?,
  url: j['url'] as String?,
  target: j['target'] as String?,
  result: j['result'] as String?,
  healthStatus: j['healthStatus'] as String?,
  healthCheckedAt: parseDate(j['healthCheckedAt']),
);

AppStatus appStatusFromJson(Map<String, dynamic> j) => AppStatus(
  manager: j['manager'] as String? ?? '',
  branch: j['branch'] as String? ?? '',
  redeployConfigured: j['redeployConfigured'] as bool? ?? false,
  cooldownSeconds: jsonInt(j['cooldownSeconds']) ?? 60,
  latestDeployment: j['latestDeployment'] == null
      ? null
      : deploymentFromJson(j['latestDeployment'] as Map<String, dynamic>),
);

AppHealth healthFromJson(Map<String, dynamic> j) => AppHealth(
  ok: j['ok'] as bool? ?? false,
  statusCode: jsonInt(j['statusCode']),
  latencyMs: jsonInt(j['latencyMs']),
  detail: j['detail'] as String? ?? '',
  checkedAt: parseDate(j['checkedAt']),
);

SystemOverview overviewFromJson(Map<String, dynamic> j) => SystemOverview(
  integrations: {
    for (final e in (j['integrations'] as Map? ?? const {}).entries)
      e.key.toString(): e.value == true,
  },
  retentionDays: jsonInt(j['retentionDays']) ?? 0,
  backupCount: jsonInt(j['backupCount']) ?? 0,
  backupBytes: jsonInt(j['backupBytes']) ?? 0,
  bucketBytes: jsonInt(j['bucketBytes']),
);

Options _idempotent(String key) => Options(headers: {'Idempotency-Key': key});

class SystemRemoteDataSource {
  SystemRemoteDataSource(this._dio);
  final Dio _dio;

  Future<SystemOverview> overview() async =>
      overviewFromJson(jsonMap(await _dio.get(Endpoints.systemOverview)));

  Future<Paged<SystemJob>> jobs(
    ListParams p, {
    JobType? type,
    JobStatus? status,
  }) async => Paged.fromJson(
    jsonMap(
      await _dio.get(
        Endpoints.systemJobs,
        queryParameters: {
          'pageNumber': p.page,
          'pageSize': p.pageSize,
          if (type != null) 'type': type.api,
          if (status != null) 'status': status.api,
        },
      ),
    ),
    jobFromJson,
  );

  Future<SystemJob> job(int id) async =>
      jobFromJson(jsonMap(await _dio.get(Endpoints.systemJob(id))));

  // Backups

  Future<Paged<DbBackup>> backups(ListParams p) async => Paged.fromJson(
    jsonMap(
      await _dio.get(
        Endpoints.systemBackups,
        queryParameters: {'pageNumber': p.page, 'pageSize': p.pageSize},
      ),
    ),
    backupFromJson,
  );

  Future<DbBackup> backup(int id) async =>
      backupFromJson(jsonMap(await _dio.get(Endpoints.systemBackup(id))));

  Future<SystemJob> startBackup(String? note, String key) async {
    final trimmed = note?.trim() ?? '';
    return jobFromJson(
      jsonMap(
        await _dio.post(
          Endpoints.systemBackups,
          data: {if (trimmed.isNotEmpty) 'note': trimmed},
          options: _idempotent(key),
        ),
      ),
    );
  }

  Future<BackupProgress> backupStatus(int id) async {
    final j = jsonMap(await _dio.get(Endpoints.systemBackupStatus(id)));
    return BackupProgress(
      backupId: jsonInt(j['backupId']) ?? id,
      status: BackupStatus.fromApi(j['status'] as String?),
      job: jobFromJson(j['job'] as Map<String, dynamic>),
    );
  }

  Future<DownloadTicket> downloadTicket(int id) async {
    final j = jsonMap(await _dio.get(Endpoints.systemBackupDownload(id)));
    return DownloadTicket(
      backupId: jsonInt(j['backupId']) ?? id,
      filename: j['filename'] as String? ?? 'backup-$id.dump',
      sizeBytes: jsonInt(j['sizeBytes']),
      sha256: (j['sha256'] as String? ?? '').toLowerCase(),
      request: signedRequestFromJson(j['request'] as Map<String, dynamic>),
    );
  }

  Future<void> deleteBackup(int id, int confirm) => _dio.delete(
    Endpoints.systemBackup(id),
    queryParameters: {'confirm': confirm},
  );

  Future<UploadTicket> uploadTicket(UploadDraft draft) async {
    final j = jsonMap(
      await _dio.post(Endpoints.systemRestoreUploadUrl, data: draft.toJson()),
    );
    return UploadTicket(
      backupId: jsonInt(j['backupId'])!,
      upload: signedRequestFromJson(j['upload'] as Map<String, dynamic>),
    );
  }

  // Recovery points

  Future<Paged<RecoveryPoint>> recoveryPoints(ListParams p) async =>
      Paged.fromJson(
        jsonMap(
          await _dio.get(
            Endpoints.systemRecoveryPoints,
            queryParameters: {'pageNumber': p.page, 'pageSize': p.pageSize},
          ),
        ),
        recoveryPointFromJson,
      );

  Future<SystemJob> createRecoveryPoint(String? label, String key) async {
    final trimmed = label?.trim() ?? '';
    return jobFromJson(
      jsonMap(
        await _dio.post(
          Endpoints.systemRecoveryPoints,
          data: {if (trimmed.isNotEmpty) 'label': trimmed},
          options: _idempotent(key),
        ),
      ),
    );
  }

  Future<SystemJob> deleteRecoveryPoint(
    String id,
    String confirm,
    String key,
  ) async => jobFromJson(
    jsonMap(
      await _dio.delete(
        Endpoints.systemRecoveryPoint(id),
        queryParameters: {'confirm': confirm},
        options: _idempotent(key),
      ),
    ),
  );

  // Restore

  Future<RestorePreview> validateRestore(RestoreSource source) async =>
      previewFromJson(
        jsonMap(
          await _dio.post(
            Endpoints.systemRestoreValidate,
            data: source.toJson(),
          ),
        ),
      );

  Future<SystemJob> startRestore(
    RestoreSource source,
    String confirmation,
    String password,
    String key,
  ) async => jobFromJson(
    jsonMap(
      await _dio.post(
        Endpoints.systemRestore,
        data: {
          ...source.toJson(),
          'confirmation': confirmation,
          'password': password,
        },
        options: _idempotent(key),
      ),
    ),
  );

  Future<SystemJob> restoreJob(int id) async =>
      jobFromJson(jsonMap(await _dio.get(Endpoints.systemRestoreJob(id))));

  // Application

  Future<AppStatus> appStatus() async => appStatusFromJson(
    jsonMap(await _dio.get(Endpoints.systemApplicationStatus)),
  );

  Future<Paged<Deployment>> deployments(ListParams p) async => Paged.fromJson(
    jsonMap(
      await _dio.get(
        Endpoints.systemDeployments,
        queryParameters: {'pageNumber': p.page, 'pageSize': p.pageSize},
      ),
    ),
    deploymentFromJson,
  );

  Future<AppHealth> health() async =>
      healthFromJson(jsonMap(await _dio.get(Endpoints.systemHealth)));

  Future<SystemJob> redeploy(String confirmation, String key) async =>
      jobFromJson(
        jsonMap(
          await _dio.post(
            Endpoints.systemRedeploy,
            data: {'confirmation': confirmation},
            options: _idempotent(key),
          ),
        ),
      );
}
