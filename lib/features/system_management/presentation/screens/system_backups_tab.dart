import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/system_job.dart';
import '../providers/system_providers.dart';
import '../widgets/system_actions.dart';
import '../widgets/system_widgets.dart';

enum _BackupAction { download, restore, delete }

/// The portable `.dump` backups of the development database.
class SystemBackupsTab extends ConsumerWidget {
  const SystemBackupsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canBackup =
        ref.watch(systemOverviewProvider).valueOrNull?.canBackup ?? false;
    return PagedListScreen<DbBackup>(
      provider: backupsControllerProvider,
      emptyMessage: canBackup
          ? 'No backups yet. Back up the database to keep a copy.'
          : 'No backups yet.',
      emptyIcon: Icons.archive_outlined,
      actions: [
        if (canBackup)
          FilledButton.icon(
            onPressed: () => startBackupFlow(context, ref),
            icon: const Icon(Icons.backup_outlined),
            label: const Text('Back up now'),
          ),
      ],
      itemBuilder: (context, b) => _BackupCard(backup: b),
    );
  }
}

class _BackupCard extends ConsumerWidget {
  const _BackupCard({required this.backup});
  final DbBackup backup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = backup;
    final t = Theme.of(context).textTheme;
    final ready = b.status.isReady;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: b.status.isOpen
            ? () => openJob(context, b.backupId, JobSource.backup)
            : null,
        leading: Icon(
          b.isUploaded ? Icons.upload_file_rounded : Icons.archive_outlined,
        ),
        title: Text(b.filename, overflow: TextOverflow.ellipsis),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: Gap.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  '#${b.backupId}',
                  formatBytes(b.sizeBytes),
                  formatDhakaDateTime(b.createdAt),
                ].join(' · '),
                style: t.bodySmall,
              ),
              const SizedBox(height: Gap.xs),
              Wrap(
                spacing: Gap.sm,
                children: [
                  StatusBadge(b.status.label, tone: b.status.tone),
                  if (b.isUploaded)
                    const StatusBadge('Uploaded', tone: BadgeTone.neutral),
                  if (b.verified)
                    const StatusBadge(
                      'Checksum verified',
                      tone: BadgeTone.info,
                    ),
                ],
              ),
              if (b.expiresAt != null && ready)
                Padding(
                  padding: const EdgeInsets.only(top: Gap.xs),
                  child: Text(
                    'May be deleted after ${formatDhakaDate(b.expiresAt)}. '
                    'Nothing deletes it automatically.',
                    style: t.bodySmall,
                  ),
                ),
            ],
          ),
        ),
        isThreeLine: true,
        trailing: b.status == BackupStatus.deleted
            ? null
            : PopupMenuButton<_BackupAction>(
                tooltip: 'Backup actions',
                onSelected: (a) => switch (a) {
                  _BackupAction.download => downloadBackupFlow(
                    context,
                    ref,
                    b.backupId,
                  ),
                  _BackupAction.restore => openRestore(
                    context,
                    'BACKUP',
                    '${b.backupId}',
                  ),
                  _BackupAction.delete => deleteBackupFlow(
                    context,
                    ref,
                    b.backupId,
                  ),
                },
                itemBuilder: (_) => [
                  if (b.status == BackupStatus.available)
                    const PopupMenuItem(
                      value: _BackupAction.download,
                      child: Text('Download'),
                    ),
                  if (ready)
                    const PopupMenuItem(
                      value: _BackupAction.restore,
                      child: Text('Restore from this…'),
                    ),
                  if (!b.status.isOpen)
                    const PopupMenuItem(
                      value: _BackupAction.delete,
                      child: Text('Delete file'),
                    ),
                ],
              ),
      ),
    );
  }
}
