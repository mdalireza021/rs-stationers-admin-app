/// A request the app sends straight to the storage bucket: a signed URL that
/// stops working at [expiresAt]. Never log, store or share it, and send no
/// `Token` or `deviceId` header with it.
class SignedRequest {
  const SignedRequest({
    required this.url,
    required this.method,
    required this.headers,
    this.expiresAt,
  });
  final String url;
  final String method;
  final Map<String, String> headers;
  final DateTime? expiresAt;

  @override
  String toString() => 'SignedRequest($method, <signed url>)';
}

class DownloadTicket {
  const DownloadTicket({
    required this.backupId,
    required this.filename,
    required this.sizeBytes,
    required this.sha256,
    required this.request,
  });
  final int backupId;
  final String filename;
  final int? sizeBytes;

  /// Lower case hex, to compare with the downloaded file.
  final String sha256;
  final SignedRequest request;
}

class UploadTicket {
  const UploadTicket({required this.backupId, required this.upload});
  final int backupId;
  final SignedRequest upload;
}

/// What the server needs to expect an uploaded dump.
class UploadDraft {
  const UploadDraft({
    required this.filename,
    required this.sizeBytes,
    required this.sha256,
  });
  final String filename;
  final int sizeBytes;
  final String sha256;

  Map<String, dynamic> toJson() => {
    'filename': filename,
    'sizeBytes': sizeBytes,
    'sha256': sha256,
  };
}

/// Where a restore takes its data from.
sealed class RestoreSource {
  const RestoreSource();

  /// The `type` the API expects.
  String get type;

  Map<String, dynamic> toJson();
}

class RestoreFromBackup extends RestoreSource {
  const RestoreFromBackup(this.backupId);
  final int backupId;
  @override
  String get type => 'BACKUP';
  @override
  Map<String, dynamic> toJson() => {'type': type, 'backupId': backupId};
}

class RestoreFromRecoveryPoint extends RestoreSource {
  const RestoreFromRecoveryPoint(this.recoveryPointId);
  final String recoveryPointId;
  @override
  String get type => 'RECOVERY_POINT';
  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'recoveryPointId': recoveryPointId,
  };
}

class RestoreToTimestamp extends RestoreSource {
  const RestoreToTimestamp(this.timestamp);
  final DateTime timestamp;
  @override
  String get type => 'TIMESTAMP';
  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'timestamp': timestamp.toUtc().toIso8601String(),
  };
}

enum CheckResult {
  passed,
  failed,
  deferred;

  static CheckResult fromApi(String? v) => values.firstWhere(
    (r) => r.name == v,
    // Anything the app does not know counts as a failure: never allow a
    // restore on a result it cannot read.
    orElse: () => failed,
  );
}

class RestoreCheck {
  const RestoreCheck({
    required this.name,
    required this.result,
    required this.detail,
  });
  final String name;
  final CheckResult result;
  final String detail;
}

/// The preview that fills the confirmation screen.
class RestorePreview {
  const RestorePreview({
    required this.type,
    required this.source,
    required this.targetBranchId,
    required this.recoveryTimestamp,
    required this.consequences,
    required this.confirmationPhrase,
    required this.checks,
    required this.restorable,
    this.backupId,
  });
  final String type;
  final String source;
  final String targetBranchId;
  final DateTime? recoveryTimestamp;

  /// Every line must be shown before the user confirms.
  final List<String> consequences;

  /// What the user must type, exactly.
  final String confirmationPhrase;
  final List<RestoreCheck> checks;

  /// False when a check failed: disable the Restore button.
  final bool restorable;
  final int? backupId;

  List<RestoreCheck> get failedChecks => [
    for (final c in checks)
      if (c.result == CheckResult.failed) c,
  ];
}
