import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/permissions.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/activity_log_entry.dart';
import '../providers/activity_log_providers.dart';

class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  bool _clearing = false;

  Future<void> _clear() async {
    final total = ref
        .read(activityLogControllerProvider)
        .valueOrNull
        ?.totalCount;
    final ok = await confirmDialog(
      context,
      title: 'Clear the activity log',
      message: total == null
          ? 'Delete all entries? This cannot be undone.'
          : 'Delete all $total ${total == 1 ? 'entry' : 'entries'}? '
                'This cannot be undone.',
      confirm: 'Delete all',
      destructive: true,
      icon: Icons.delete_sweep_rounded,
    );
    if (!ok || !mounted) return;
    setState(() => _clearing = true);
    final r = await clearActivityLog(ref);
    if (!mounted) return;
    setState(() => _clearing = false);
    switch (r) {
      case Ok(:final value):
        AppToast.success(context, 'Deleted $value entries');
      case Err(:final failure):
        AppToast.error(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canClear = !ref
        .watch(deniedPermissionsProvider)
        .contains('ManageActivityLog');
    void open(ActivityLogEntry e) =>
        context.push('/activity/${e.activityLogId}', extra: e);

    return PagedListScreen<ActivityLogEntry>(
      provider: activityLogControllerProvider,
      searchHint: 'Search summary or route',
      actions: [
        if (canClear && Breakpoints.isWide(context))
          OutlinedButton.icon(
            onPressed: _clearing ? null : _clear,
            icon: const Icon(Icons.delete_sweep_rounded),
            label: const Text('Clear all'),
          )
        else if (canClear)
          IconButton(
            tooltip: 'Clear all',
            onPressed: _clearing ? null : _clear,
            icon: const Icon(Icons.delete_sweep_rounded),
          ),
      ],
      onRowTap: open,
      columns: [
        TableColumnSpec<ActivityLogEntry>(
          'Method',
          (_, e) => StatusBadge(
            e.method,
            tone: e.method == 'DELETE' ? BadgeTone.danger : BadgeTone.neutral,
          ),
          width: 88,
        ),
        TableColumnSpec.text<ActivityLogEntry>(
          'Summary',
          (e) => e.summary ?? e.route,
          flex: 6,
          strong: true,
        ),
        TableColumnSpec.text<ActivityLogEntry>(
          'Permission',
          (e) => e.permission,
          flex: 3,
        ),
        TableColumnSpec.text<ActivityLogEntry>(
          'Admin',
          (e) => '#${e.customerId}',
          width: 80,
          numeric: true,
        ),
        TableColumnSpec.text<ActivityLogEntry>(
          'When',
          (e) => formatDhakaDateTime(e.createdAt),
          flex: 3,
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        onTap: () => open(item),
        title: item.title,
        subtitle:
            'Admin #${item.customerId} · ${item.permission} · ${formatDhakaDateTime(item.createdAt)}',
        trailing: StatusBadge(
          item.method,
          tone: item.method == 'DELETE' ? BadgeTone.danger : BadgeTone.neutral,
        ),
      ),
    );
  }
}
