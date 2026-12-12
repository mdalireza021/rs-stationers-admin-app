import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../domain/entities/system_job.dart';
import '../providers/system_providers.dart';
import '../widgets/system_widgets.dart';

/// Follows one job until it finishes. For a restore it keeps the way back
/// (the recovery point made just before) in view.
class SystemJobScreen extends ConsumerWidget {
  const SystemJobScreen({super.key, required this.id, required this.source});
  final int id;
  final JobSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = (source: source, id: id);
    final job = ref.watch(jobProvider(target)).valueOrNull;
    final title = source == JobSource.backup ? 'Backup $id' : 'Job $id';
    return Scaffold(
      appBar: AppBar(title: PageTitle(title, section: 'System')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
          child: ListView(
            padding: const EdgeInsets.all(Gap.md),
            children: [
              JobProgressCard(
                target: target,
                // Every list behind this page may show the new state.
                onFinished: (_) => invalidateSystem(ref),
              ),
              if (job != null && job.type.isRestore) ...[
                const SizedBox(height: Gap.md),
                _WayBack(job: job),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The recovery point made before a restore: the way back if it went wrong.
class _WayBack extends StatelessWidget {
  const _WayBack({required this.job});
  final SystemJob job;

  @override
  Widget build(BuildContext context) {
    final id = job.preRestoreRecoveryPointId;
    if (id == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('The way back', style: t.titleMedium),
            const SizedBox(height: Gap.xs),
            const Text(
              'The database was saved just before this restore. If it went '
              'wrong, restore this recovery point.',
            ),
            const SizedBox(height: Gap.sm),
            SelectableText(id),
            if (job.status == JobStatus.completed ||
                job.status == JobStatus.failed) ...[
              const SizedBox(height: Gap.sm),
              OutlinedButton.icon(
                onPressed: () =>
                    context.push('/system/restore?type=RECOVERY_POINT&id=$id'),
                icon: const Icon(Icons.undo_rounded),
                label: const Text('Restore it'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
