import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/format.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/system_application.dart';
import '../../domain/entities/system_job.dart';
import '../providers/system_providers.dart';

/// "1.4 MB", for file and bucket sizes.
String formatBytes(int? bytes) {
  if (bytes == null) return '-';
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var v = bytes / 1024;
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v >= 10 ? 0 : 1)} ${units[i]}';
}

String formatDuration(int? ms) {
  if (ms == null) return '-';
  if (ms < 1000) return '$ms ms';
  final s = ms / 1000;
  if (s < 60) return '${s.toStringAsFixed(s >= 10 ? 0 : 1)} s';
  return '${s ~/ 60} min ${(s % 60).round()} s';
}

extension JobStatusTone on JobStatus {
  BadgeTone get tone => switch (this) {
    JobStatus.completed => BadgeTone.success,
    JobStatus.failed => BadgeTone.danger,
    JobStatus.cancelled => BadgeTone.neutral,
    JobStatus.running => BadgeTone.info,
    JobStatus.queued || JobStatus.pending => BadgeTone.warning,
  };
}

extension BackupStatusTone on BackupStatus {
  BadgeTone get tone => switch (this) {
    BackupStatus.available || BackupStatus.valid => BadgeTone.success,
    BackupStatus.failed || BackupStatus.invalid => BadgeTone.danger,
    BackupStatus.deleted => BadgeTone.neutral,
    BackupStatus.running => BadgeTone.info,
    BackupStatus.pending || BackupStatus.pendingUpload => BadgeTone.warning,
  };
}

extension DeploymentStateTone on DeploymentState {
  BadgeTone get tone => switch (this) {
    DeploymentState.ready => BadgeTone.success,
    DeploymentState.error => BadgeTone.danger,
    DeploymentState.canceled || DeploymentState.unknown => BadgeTone.neutral,
    DeploymentState.building => BadgeTone.info,
    DeploymentState.queued || DeploymentState.triggered => BadgeTone.warning,
  };
}

/// A label and its value on one line, for the details of a record.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.selectable = false});
  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final text = Text(value, style: t.textTheme.bodyMedium);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: t.textTheme.bodySmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: selectable ? SelectableText(value) : text),
        ],
      ),
    );
  }
}

/// A job as a list row: type, status, when and how long.
class JobTile extends StatelessWidget {
  const JobTile({super.key, required this.job, this.onTap});
  final SystemJob job;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final parts = [
      '#${job.jobId}',
      formatDhakaDateTime(job.createdAt),
      if (job.durationMs != null) formatDuration(job.durationMs),
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        title: Text(job.type.label),
        subtitle: Text(
          [
            parts.join(' · '),
            if (job.status == JobStatus.failed && job.error != null) job.error!,
          ].join('\n'),
          style: t.bodySmall,
        ),
        isThreeLine: job.status == JobStatus.failed && job.error != null,
        trailing: StatusBadge(job.status.label, tone: job.status.tone),
      ),
    );
  }
}

/// Follows one job: Queued, Running, Done, and the way out if it failed.
///
/// Polls through [jobProvider] and stops by itself. The job carries on at the
/// server if the user leaves, and stays in the job history.
class JobProgressCard extends ConsumerWidget {
  const JobProgressCard({super.key, required this.target, this.onFinished});
  final JobTarget target;

  /// Called once with the final state, to refresh the lists behind.
  final void Function(SystemJob job)? onFinished;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(jobProvider(target), (_, next) {
      final job = next.valueOrNull;
      if (job != null && job.status.isFinal) onFinished?.call(job);
    });
    final async = ref.watch(jobProvider(target));
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(Gap.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => ErrorState(
        error: e,
        onRetry: () => ref.invalidate(jobProvider(target)),
      ),
      data: (job) => JobDetailsCard(job: job),
    );
  }
}

/// The state of a job and everything known about it.
class JobDetailsCard extends StatelessWidget {
  const JobDetailsCard({super.key, required this.job});
  final SystemJob job;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final failed = job.status == JobStatus.failed;
    final validation = job.validationLines;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(job.type.label, style: t.textTheme.titleMedium),
                ),
                StatusBadge(job.status.label, tone: job.status.tone),
              ],
            ),
            const SizedBox(height: Gap.md),
            _Stepper(status: job.status),
            if (!job.status.isFinal) ...[
              const SizedBox(height: Gap.md),
              const LinearProgressIndicator(minHeight: 3),
              const SizedBox(height: Gap.sm),
              Text(
                'You can leave this screen. The job keeps running on the '
                'server and stays in the job history.',
                style: t.textTheme.bodySmall?.copyWith(
                  color: s.onSurfaceVariant,
                ),
              ),
            ],
            if (failed) ...[
              const SizedBox(height: Gap.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Gap.sm + 4),
                decoration: BoxDecoration(
                  color: s.errorContainer,
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: Text(
                  '${job.error ?? 'The job failed.'}\nJob #${job.jobId}',
                  style: TextStyle(color: s.onErrorContainer),
                ),
              ),
            ],
            const SizedBox(height: Gap.md),
            InfoRow('Job', '#${job.jobId}'),
            InfoRow('Created', formatDhakaDateTime(job.createdAt)),
            if (job.startedAt != null)
              InfoRow('Started', formatDhakaDateTime(job.startedAt)),
            if (job.completedAt != null)
              InfoRow('Finished', formatDhakaDateTime(job.completedAt)),
            if (job.durationMs != null)
              InfoRow('Took', formatDuration(job.durationMs)),
            if (job.filename != null) InfoRow('File', job.filename!),
            if (job.sizeBytes != null)
              InfoRow('Size', formatBytes(job.sizeBytes)),
            if (job.targetBranchId != null)
              InfoRow('Branch', job.targetBranchId!),
            if (job.recoveryPointId != null)
              InfoRow(
                'Recovery point',
                job.recoveryPointName ?? job.recoveryPointId!,
              ),
            if (job.workflowRunId != null)
              InfoRow('Workflow run', job.workflowRunId!),
            if (validation.isNotEmpty) ...[
              const SizedBox(height: Gap.sm),
              Text('Checks after the restore', style: t.textTheme.titleSmall),
              for (final line in validation)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(line, style: t.textTheme.bodySmall),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.status});
  final JobStatus status;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    // 0 queued, 1 running, 2 done
    final step = switch (status) {
      JobStatus.pending || JobStatus.queued => 0,
      JobStatus.running => 1,
      _ => 2,
    };
    final failed = status == JobStatus.failed || status == JobStatus.cancelled;
    Widget dot(int i, String label) {
      final reached = i <= step;
      final bad = failed && i == 2;
      final color = bad
          ? s.error
          : reached
          ? s.primary
          : s.outlineVariant;
      return Expanded(
        child: Column(
          children: [
            Icon(
              bad
                  ? Icons.cancel_rounded
                  : reached
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked,
              color: color,
            ),
            const SizedBox(height: 2),
            Text(
              bad
                  ? (status == JobStatus.failed ? 'Failed' : 'Cancelled')
                  : label,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      );
    }

    return Row(children: [dot(0, 'Queued'), dot(1, 'Running'), dot(2, 'Done')]);
  }
}

/// Opens the page that follows a job.
void openJob(BuildContext context, int id, JobSource source) =>
    context.push('/system/jobs/$id?source=${source.name}');

/// Why the whole feature is unavailable, when that is the reason.
String? systemDisabledMessage(Object error) =>
    error is Failure && error.code == 'SYSTEM_MANAGEMENT_DISABLED'
    ? 'System management is switched off on this server. It only runs on the '
          'development environment.'
    : null;
