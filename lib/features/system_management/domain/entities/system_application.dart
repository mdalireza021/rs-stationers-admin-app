/// The state of a Vercel deployment the system triggered.
enum DeploymentState {
  triggered('TRIGGERED', 'Triggered'),
  queued('QUEUED', 'Queued'),
  building('BUILDING', 'Building'),
  ready('READY', 'Ready'),
  error('ERROR', 'Failed'),
  canceled('CANCELED', 'Cancelled'),
  unknown('UNKNOWN', 'Unknown');

  const DeploymentState(this.api, this.label);
  final String api;
  final String label;

  static DeploymentState fromApi(String? v) =>
      values.firstWhere((s) => s.api == v, orElse: () => unknown);

  bool get isFinal => this == ready || this == error || this == canceled;
}

class Deployment {
  const Deployment({
    required this.deploymentId,
    required this.state,
    this.jobId,
    this.triggeredBy,
    this.triggeredAt,
    this.branch,
    this.vercelDeploymentId,
    this.url,
    this.target,
    this.result,
    this.healthStatus,
    this.healthCheckedAt,
  });
  final int deploymentId;
  final DeploymentState state;
  final int? jobId;
  final int? triggeredBy;
  final DateTime? triggeredAt;
  final String? branch;
  final String? vercelDeploymentId;
  final String? url;

  /// `null` for a preview deployment. `production` means a misconfigured hook.
  final String? target;
  final String? result;
  final String? healthStatus;
  final DateTime? healthCheckedAt;

  bool get hitProduction => target == 'production';
}

class AppStatus {
  const AppStatus({
    required this.manager,
    required this.branch,
    required this.redeployConfigured,
    required this.cooldownSeconds,
    this.latestDeployment,
  });
  final String manager;
  final String branch;
  final bool redeployConfigured;
  final int cooldownSeconds;
  final Deployment? latestDeployment;

  /// What the user types to confirm a redeploy.
  String get confirmationPhrase => 'REDEPLOY $branch';
}

class AppHealth {
  const AppHealth({
    required this.ok,
    required this.detail,
    this.statusCode,
    this.latencyMs,
    this.checkedAt,
  });
  final bool ok;
  final int? statusCode;
  final int? latencyMs;
  final String detail;
  final DateTime? checkedAt;
}

/// Which integrations the server has set up (never their values).
class SystemOverview {
  const SystemOverview({
    required this.integrations,
    required this.retentionDays,
    required this.backupCount,
    required this.backupBytes,
    this.bucketBytes,
  });
  final Map<String, bool> integrations;
  final int retentionDays;
  final int backupCount;
  final int backupBytes;
  final int? bucketBytes;

  bool _on(String k) => integrations[k] ?? false;

  /// Backups need Neon, storage, the GitHub worker and its callback.
  bool get canBackup =>
      _on('neon') &&
      _on('objectStorage') &&
      _on('githubActions') &&
      _on('workerCallback');

  bool get canRedeploy => _on('vercelDeployHook');
}
