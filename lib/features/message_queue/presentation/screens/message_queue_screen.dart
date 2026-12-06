import 'package:flutter/material.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/queued_email.dart';
import '../providers/message_queue_providers.dart';

class MessageQueueScreen extends StatelessWidget {
  const MessageQueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<QueuedEmail>(
      provider: messageQueueControllerProvider,
      searchHint: 'Search recipient or subject',
      filters: [
        FilterSpec(
          key: 'status',
          label: 'Status',
          options: {'Queued': 'Queued', 'Sent': 'Sent', 'Failed': 'Failed'},
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        title: item.subject,
        subtitle:
            '${item.to} · ${formatDhakaDateTime(item.createdAt)}${item.lastError == null ? '' : '\n${item.lastError}'}',

        trailing: StatusBadge(
          item.status,
          tone: item.status == 'Sent'
              ? BadgeTone.success
              : item.status == 'Failed'
              ? BadgeTone.danger
              : BadgeTone.warning,
        ),
      ),
    );
  }
}
