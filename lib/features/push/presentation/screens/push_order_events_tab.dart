import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/push.dart';
import '../providers/push_providers.dart';

/// The seven order events: the wording each push uses, and whether it is sent.
class PushOrderEventsTab extends ConsumerWidget {
  const PushOrderEventsTab({super.key});

  static void _open(BuildContext context, PushEventTemplate e) =>
      context.push('/push/order-events/${e.event}');

  static Widget _badges(PushEventTemplate e) => Wrap(
    spacing: 4,
    runSpacing: 4,
    alignment: WrapAlignment.end,
    children: [
      e.enabled
          ? const StatusBadge('On', tone: BadgeTone.success)
          : const StatusBadge('Off', tone: BadgeTone.neutral),
      if (e.customized) const StatusBadge('Customized', tone: BadgeTone.info),
    ],
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      SimpleListScreen<PushEventTemplate>(
        provider: pushEventTemplatesProvider,
        emptyMessage: 'No order events',
        emptyIcon: Icons.receipt_long_outlined,
        onRowTap: (e) => _open(context, e),
        columns: [
          TableColumnSpec.text<PushEventTemplate>(
            'Event',
            (e) => e.label,
            flex: 2,
            strong: true,
          ),
          TableColumnSpec.text<PushEventTemplate>(
            'Sent when',
            (e) => e.description,
            flex: 3,
          ),
          TableColumnSpec.text<PushEventTemplate>(
            'Title',
            (e) => e.title,
            flex: 3,
          ),
          TableColumnSpec<PushEventTemplate>(
            'Status',
            (_, e) => Align(alignment: Alignment.centerLeft, child: _badges(e)),
            flex: 2,
          ),
        ],
        itemBuilder: (context, e) => ListCard(
          onTap: () => _open(context, e),
          title: '${e.label}: ${e.title}',
          subtitle: '${e.description}\n${e.body}',
          trailing: _badges(e),
        ),
      );
}
