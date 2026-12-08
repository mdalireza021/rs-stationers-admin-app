import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/activity_log_entry.dart';
import '../providers/activity_log_providers.dart';

class ActivityLogScreen extends StatelessWidget {
  const ActivityLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<ActivityLogEntry>(
      provider: activityLogControllerProvider,
      searchHint: 'Search summary or route',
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
        title: item.summary ?? '${item.method} ${item.route}',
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
