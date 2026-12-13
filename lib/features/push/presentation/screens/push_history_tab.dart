import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../domain/entities/push.dart';
import '../providers/push_providers.dart';
import '../widgets/push_widgets.dart';

/// Every push sent in the last 90 days, newest first. Filter by status
/// ("Failed" shows what did not go out) and by kind.
class PushHistoryTab extends ConsumerWidget {
  const PushHistoryTab({super.key});

  /// There is no GET for one send: the detail screen gets the row itself.
  static void _open(BuildContext context, PushNotification p) =>
      context.push('/push/history/${p.pushNotificationId}', extra: p);

  static String _what(PushNotification p) =>
      p.kind == 'order' ? 'Order · ${p.event ?? ''}' : 'Campaign';

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      PagedListScreen<PushNotification>(
        provider: pushHistoryControllerProvider,
        emptyMessage: 'Nothing sent yet',
        emptyIcon: Icons.notifications_none_rounded,
        filters: const [
          FilterSpec(
            key: 'status',
            label: 'Status',
            options: {
              'failed': 'Failed',
              'partial': 'Partly sent',
              'sending': 'Sending',
              'sent': 'Sent',
              'skipped': 'Skipped',
            },
          ),
          FilterSpec(
            key: 'kind',
            label: 'Kind',
            options: {'campaign': 'Campaigns', 'order': 'Order updates'},
          ),
        ],
        onRowTap: (p) => _open(context, p),
        columns: [
          TableColumnSpec.text<PushNotification>(
            'Title',
            (p) => p.title ?? '-',
            flex: 4,
            strong: true,
          ),
          TableColumnSpec.text<PushNotification>('Kind', _what, flex: 2),
          TableColumnSpec.text<PushNotification>(
            'To',
            (p) => p.targetLabel,
            flex: 2,
          ),
          TableColumnSpec<PushNotification>(
            'Status',
            (_, p) => Align(
              alignment: Alignment.centerLeft,
              child: PushStatusBadge(p.status),
            ),
            flex: 2,
          ),
          TableColumnSpec.text<PushNotification>(
            'Sent / failed',
            (p) => '${p.sentCount} / ${p.failedCount}',
            flex: 2,
            numeric: true,
          ),
          TableColumnSpec.text<PushNotification>(
            'When',
            (p) => formatDhakaDateTime(p.createdAt),
            flex: 3,
          ),
        ],
        itemBuilder: (context, p) => ListCard(
          onTap: () => _open(context, p),
          title: p.title ?? 'Push #${p.pushNotificationId}',
          subtitle:
              '${_what(p)} · ${p.targetLabel}\n'
              '${p.sentCount} sent, ${p.failedCount} failed · '
              '${formatDhakaDateTime(p.createdAt)}',
          trailing: PushStatusBadge(p.status),
        ),
      );
}
