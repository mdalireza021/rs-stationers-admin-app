/// What a system job does. `fromApi` maps an unknown value to [other] so a
/// newer server never breaks the history screen.
enum JobType {
  backup('BACKUP', 'Backup'),
  backupDelete('BACKUP_DELETE', 'Delete backup'),
  recoveryPointCreate('RECOVERY_POINT_CREATE', 'Create recovery point'),
  recoveryPointDelete('RECOVERY_POINT_DELETE', 'Delete recovery point'),
  restoreDump('RESTORE_DUMP', 'Restore from file'),
  restoreRecoveryPoint('RESTORE_RECOVERY_POINT', 'Restore from recovery point'),
  redeploy('REDEPLOY', 'Redeploy'),
  other('OTHER', 'Other');

  const JobType(this.api, this.label);
  final String api;
  final String label;

  static JobType fromApi(String? v) =>
      values.firstWhere((t) => t.api == v, orElse: () => other);

  bool get isRestore => this == restoreDump || this == restoreRecoveryPoint;

  /// The types the job history can filter by.
  static List<JobType> get filterable => [
    for (final t in values)
      if (t != other) t,
  ];
}

enum JobStatus {
  pending('PENDING', 'Pending'),
  queued('QUEUED', 'Queued'),
  running('RUNNING', 'Running'),
  completed('COMPLETED', 'Done'),
  failed('FAILED', 'Failed'),
  cancelled('CANCELLED', 'Cancelled');

  const JobStatus(this.api, this.label);
  final String api;
  final String label;

  static JobStatus fromApi(String? v) =>
      values.firstWhere((s) => s.api == v, orElse: () => pending);

  /// A finished job never changes again: stop polling.
  bool get isFinal => this == completed || this == failed || this == cancelled;
}

/// One background job (backup, restore, recovery point, redeploy).
class SystemJob {
  const SystemJob({
    required this.jobId,
    required this.type,
    required this.status,
    this.backupId,
    this.filename,
    this.sizeBytes,
    this.sha256,
    this.sourceBranchId,
    this.targetBranchId,
    this.pgVersion,
    this.startedAt,
    this.completedAt,
    this.durationMs,
    this.initiatedBy,
    this.error,
    this.workflowRunId,
    this.createdAt,
    this.details = const {},
  });

  final int jobId;
  final JobType type;
  final JobStatus status;
  final int? backupId;
  final String? filename;
  final int? sizeBytes;
  final String? sha256;
  final String? sourceBranchId;
  final String? targetBranchId;
  final String? pgVersion;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final int? durationMs;
  final int? initiatedBy;

  /// Display-only text; never parse it.
  final String? error;
  final String? workflowRunId;
  final DateTime? createdAt;
  final Map<String, dynamic> details;

  /// The recovery point a `RECOVERY_POINT_CREATE` job made.
  String? get recoveryPointId => details['recoveryPointId'] as String?;
  String? get recoveryPointName => details['recoveryPointName'] as String?;

  /// The way back after a restore: a recovery point of the branch as it was.
  String? get preRestoreRecoveryPointId =>
      details['preRestoreRecoveryPointId'] as String?;

  /// What a finished restore checked afterwards, as lines for the screen.
  /// Worker restores report counts, Neon restores a list of checks.
  List<String> get validationLines {
    final v = details['validation'];
    if (v is Map) {
      return [for (final e in v.entries) '${e.key}: ${e.value}'];
    }
    if (v is List) {
      return [
        for (final c in v.whereType<Map>())
          '${c['name']}: ${c['detail']} (${c['result']})',
      ];
    }
    return const [];
  }
}

/// A backup file and where it stands.
enum BackupStatus {
  pending('PENDING', 'Queued'),
  running('RUNNING', 'Running'),
  available('AVAILABLE', 'Ready'),
  failed('FAILED', 'Failed'),
  deleted('DELETED', 'Deleted'),
  pendingUpload('PENDING_UPLOAD', 'Awaiting upload'),
  valid('VALID', 'Verified'),
  invalid('INVALID', 'Invalid');

  const BackupStatus(this.api, this.label);
  final String api;
  final String label;

  static BackupStatus fromApi(String? v) =>
      values.firstWhere((s) => s.api == v, orElse: () => pending);

  /// Downloadable and restorable. An uploaded file is `VALID` once checked.
  bool get isReady => this == available || this == valid;

  /// Still being made: poll it.
  bool get isOpen => this == pending || this == running;
}

class DbBackup {
  const DbBackup({
    required this.backupId,
    required this.origin,
    required this.status,
    required this.filename,
    this.sizeBytes,
    this.sha256,
    this.pgVersion,
    this.sourceBranchId,
    this.verified = false,
    this.jobId,
    this.createdBy,
    this.createdAt,
    this.expiresAt,
  });

  final int backupId;

  /// `GENERATED` (made here) or `UPLOADED`.
  final String origin;
  final BackupStatus status;
  final String filename;
  final int? sizeBytes;
  final String? sha256;
  final String? pgVersion;
  final String? sourceBranchId;
  final bool verified;
  final int? jobId;
  final int? createdBy;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  bool get isUploaded => origin == 'UPLOADED';
}

/// The answer to polling a backup: its status and the job making it.
class BackupProgress {
  const BackupProgress({
    required this.backupId,
    required this.status,
    required this.job,
  });
  final int backupId;
  final BackupStatus status;
  final SystemJob job;
}

/// A Neon branch copied from the development branch.
class RecoveryPoint {
  const RecoveryPoint({
    required this.recoveryPointId,
    required this.name,
    this.sourceBranchId,
    this.createdAt,
    this.state = '',
    this.isProtected = false,
  });
  final String recoveryPointId;
  final String name;
  final String? sourceBranchId;

  /// The moment it captures.
  final DateTime? createdAt;
  final String state;
  final bool isProtected;
}
