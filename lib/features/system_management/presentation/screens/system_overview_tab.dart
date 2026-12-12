import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/system_application.dart';
import '../providers/system_providers.dart';
import '../widgets/system_widgets.dart';

const _integrationLabels = {
  'neon': 'Neon database',
  'githubActions': 'GitHub Actions worker',
  'objectStorage': 'Backup storage',
  'workerCallback': 'Worker callback',
  'vercelDeployHook': 'Vercel deploy hook',
  'vercelApi': 'Vercel API',
  'healthCheck': 'Health check',
};

class SystemOverviewTab extends ConsumerWidget {
  const SystemOverviewTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(systemOverviewProvider);
    return async.when(
      loading: () => const DetailSkeleton(),
      error: (e, _) => ErrorState(
        error: e,
        onRetry: () => ref.invalidate(systemOverviewProvider),
      ),
      data: (o) => RefreshIndicator(
        onRefresh: () async => ref.refresh(systemOverviewProvider.future),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(Gap.md),
              children: [
                _Storage(o),
                const SizedBox(height: Gap.md),
                _Setup(o),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Storage extends StatelessWidget {
  const _Storage(this.o);
  final SystemOverview o;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Development database', style: t.titleMedium),
            const SizedBox(height: Gap.sm),
            InfoRow('Backups kept', '${o.backupCount}'),
            InfoRow('Size of backups', formatBytes(o.backupBytes)),
            InfoRow('Held in storage', formatBytes(o.bucketBytes)),
            InfoRow('Kept for', '${o.retentionDays} days'),
            const SizedBox(height: Gap.sm),
            Text(
              'Only the development database is managed here. Production is '
              'never touched.',
              style: t.bodySmall,
            ),
            const SizedBox(height: Gap.md),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.push('/system/restore?type=UPLOAD'),
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('Restore from a file'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/system/restore?type=TIMESTAMP'),
                  icon: const Icon(Icons.history_rounded),
                  label: const Text('Restore to a point in time'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Setup extends StatelessWidget {
  const _Setup(this.o);
  final SystemOverview o;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Set up on the server', style: t.titleMedium),
            const SizedBox(height: Gap.sm),
            for (final e in _integrationLabels.entries)
              if (o.integrations.containsKey(e.key))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(child: Text(e.value)),
                      StatusBadge(
                        o.integrations[e.key]! ? 'Ready' : 'Not set up',
                        tone: o.integrations[e.key]!
                            ? BadgeTone.success
                            : BadgeTone.warning,
                      ),
                    ],
                  ),
                ),
            if (!o.canBackup) ...[
              const SizedBox(height: Gap.sm),
              Text(
                'Backups need the Neon database, backup storage, the GitHub '
                'worker and its callback.',
                style: t.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
