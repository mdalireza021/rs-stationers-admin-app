import 'package:material_ui/material_ui.dart';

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
      columns: [
        TableColumnSpec.text<QueuedEmail>(
          'Subject',
          (m) => m.subject,
          flex: 5,
          strong: true,
        ),
        TableColumnSpec.text<QueuedEmail>('To', (m) => m.to, flex: 3),
        TableColumnSpec.text<QueuedEmail>(
          'Queued',
          (m) => formatDhakaDateTime(m.createdAt),
          flex: 3,
        ),
        TableColumnSpec<QueuedEmail>(
          'Status',
          (_, m) => Tooltip(
            message: m.lastError ?? '',
            child: StatusBadge(
              m.status,
              tone: m.status == 'Sent'
                  ? BadgeTone.success
                  : m.status == 'Failed'
                  ? BadgeTone.danger
                  : BadgeTone.warning,
            ),
          ),
          flex: 2,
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
