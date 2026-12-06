import 'package:flutter/material.dart';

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
