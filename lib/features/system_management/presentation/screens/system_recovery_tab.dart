import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/system_job.dart';
import '../providers/system_providers.dart';
import '../widgets/system_actions.dart';

enum _PointAction { restore, delete }

/// Neon branches copied from the development branch: instant, but limited
/// in number by the Neon plan.
class SystemRecoveryTab extends ConsumerWidget {
  const SystemRecoveryTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      PagedListScreen<RecoveryPoint>(
        provider: recoveryPointsControllerProvider,
        emptyMessage: 'No recovery points yet.',
        emptyIcon: Icons.restore_rounded,
        actions: [
          FilledButton.icon(
            onPressed: () => createRecoveryPointFlow(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('New recovery point'),
          ),
        ],
        itemBuilder: (context, p) => Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.restore_rounded),
            title: Text(p.name, overflow: TextOverflow.ellipsis),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: Gap.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Captures ${formatDhakaDateTime(p.createdAt)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    p.recoveryPointId,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (p.isProtected || p.state != 'ready')
                    Padding(
                      padding: const EdgeInsets.only(top: Gap.xs),
                      child: Wrap(
                        spacing: Gap.sm,
                        children: [
                          if (p.state != 'ready' && p.state.isNotEmpty)
                            StatusBadge(p.state, tone: BadgeTone.warning),
                          if (p.isProtected)
                            const StatusBadge(
                              'Protected',
                              tone: BadgeTone.info,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<_PointAction>(
              tooltip: 'Recovery point actions',
              onSelected: (a) => switch (a) {
                _PointAction.restore => openRestore(
                  context,
                  'RECOVERY_POINT',
                  p.recoveryPointId,
                ),
                _PointAction.delete => deleteRecoveryPointFlow(
                  context,
                  ref,
                  p.recoveryPointId,
                ),
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: _PointAction.restore,
                  child: Text('Restore to this…'),
                ),
                if (!p.isProtected)
                  const PopupMenuItem(
                    value: _PointAction.delete,
                    child: Text('Delete'),
                  ),
              ],
            ),
          ),
        ),
      );
}
