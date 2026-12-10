import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/push.dart';
import '../providers/push_providers.dart';
import '../widgets/push_widgets.dart';

/// One send from the history. The API has no GET for a single send, so the
/// history passes the row in; opened without it (a reload, a link) it points
/// back to the list. A send still `sending` can be continued here.
class PushDetailScreen extends ConsumerStatefulWidget {
  const PushDetailScreen({super.key, required this.push});
  final PushNotification? push;

  @override
  ConsumerState<PushDetailScreen> createState() => _PushDetailScreenState();
}

class _PushDetailScreenState extends ConsumerState<PushDetailScreen> {
  late PushNotification? _push = widget.push;
  bool _busy = false;

  Future<void> _continue() async {
    final p = _push;
    if (p == null || _busy) return;
    setState(() => _busy = true);
    final r = await showPushProgress(
      context,
      start: p,
      next: (id) => ref.read(continuePushUseCaseProvider)(id),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (r != null) _push = r.push;
    });
    ref.invalidate(pushHistoryControllerProvider);
    if (r?.failure case final f?) AppToast.error(context, f.message);
  }

  Widget _row(String label, String? value) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: t.labelLarge)),
          Expanded(child: SelectableText(value ?? '-')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _push;
    return Scaffold(
      appBar: AppBar(
        title: Text(p == null ? 'Push' : 'Push #${p.pushNotificationId}'),
      ),
      body: p == null
          ? EmptyState(
              icon: Icons.notifications_none_rounded,
              message: 'Open this send from the push history.',
              action: FilledButton(
                onPressed: () => context.go('/push'),
                child: const Text('Go to push notifications'),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(Gap.md),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: ContentWidth.detail,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Gap.md,
                    children: [
                      PushResultCard(p, onContinue: _busy ? null : _continue),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(Gap.md),
                          child: Column(
                            children: [
                              _row(
                                'Kind',
                                p.kind == 'order'
                                    ? 'Order update (${p.event ?? '?'})'
                                    : 'Campaign',
                              ),
                              _row('Sent to', p.targetLabel),
                              _row('Title', p.title),
                              _row('Message', p.body),
                              _row(
                                'Opens',
                                p.itemId == null
                                    ? PushItemType.of(p.itemType).label
                                    : '${PushItemType.of(p.itemType).label} #${p.itemId}',
                              ),
                              if (p.imageUrl != null)
                                _row('Picture', p.imageUrl),
                              _row('Created', formatDhakaDateTime(p.createdAt)),
                              if (p.createdByCustomerId != null)
                                _row('By admin', '#${p.createdByCustomerId}'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
