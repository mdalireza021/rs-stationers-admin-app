import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/format.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/activity_log_entry.dart';
import '../providers/activity_log_providers.dart';

/// One activity-log entry. [entry] (from the list) is shown at once; the
/// details call only adds the administrator.
class ActivityLogDetailScreen extends ConsumerWidget {
  const ActivityLogDetailScreen({
    super.key,
    required this.activityLogId,
    this.entry,
  });
  final int activityLogId;
  final ActivityLogEntry? entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = activityLogEntryProvider(activityLogId);

    // The log may have been cleared since the list loaded.
    ref.listen(provider, (_, next) {
      if (next.isLoading || next.error is! NotFoundFailure) return;
      AppToast.info(context, 'This entry no longer exists.');
      ref.read(activityLogControllerProvider.notifier).refresh();
      context.canPop() ? context.pop() : context.go('/activity');
    });

    final async = ref.watch(provider);
    final detail = async.valueOrNull;
    final shown = detail ?? entry;

    return Scaffold(
      appBar: AppBar(
        title: const PageTitle('Activity entry', section: 'Activity log'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: shown == null
              ? async.when(
                  loading: () => const DetailSkeleton(),
                  error: (e, _) => ErrorState(
                    error: e,
                    onRetry: () => ref.invalidate(provider),
                  ),
                  data: (_) => const SizedBox.shrink(),
                )
              : _Fields(
                  shown,
                  admin: detail?.admin,
                  adminLoading: detail == null && async.isLoading,
                  adminError: detail == null ? async.error : null,
                  onRetry: () => ref.invalidate(provider),
                ),
        ),
      ),
    );
  }
}

class _Fields extends StatelessWidget {
  const _Fields(
    this.entry, {
    required this.admin,
    required this.adminLoading,
    required this.adminError,
    required this.onRetry,
  });
  final ActivityLogEntry entry;
  final ActivityLogAdmin? admin;
  final bool adminLoading;
  final Object? adminError;
  final VoidCallback onRetry;

  /// Record screens the app has, by route parameter.
  static String? _link(String key, String value) =>
      key == 'orderId' ? '/orders/$value' : null;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value, {Widget? trailing}) => ListTile(
      title: Text(label),
      subtitle: SelectableText(value),
      trailing: trailing,
    );

    final Widget adminRow;
    if (adminLoading) {
      adminRow = const ListTile(
        title: Text('Administrator'),
        subtitle: Text('Loading…'),
      );
    } else if (adminError != null) {
      adminRow = ListTile(
        title: const Text('Administrator'),
        subtitle: const Text('Could not load'),
        trailing: TextButton(onPressed: onRetry, child: const Text('Retry')),
      );
    } else if (admin == null) {
      adminRow = row('Administrator', 'Deleted account (#${entry.customerId})');
    } else {
      final a = admin!;
      adminRow = row(
        'Administrator',
        [
          a.fullName ?? 'No name',
          a.email ?? 'No email',
          '#${a.customerId}',
        ].join('\n'),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        Card(
          child: Column(
            children: ListTile.divideTiles(
              context: context,
              tiles: [
                row('Summary', entry.title),
                adminRow,
                row('Permission', entry.permission),
                row('Method', entry.method),
                row('Route', entry.route),
                for (final p in entry.params.entries)
                  row(
                    p.key,
                    p.value,
                    trailing: _link(p.key, p.value) == null
                        ? null
                        : IconButton(
                            tooltip: 'Open',
                            icon: const Icon(Icons.open_in_new_rounded),
                            onPressed: () =>
                                context.push(_link(p.key, p.value)!),
                          ),
                  ),
                for (final q in entry.query.entries) row(q.key, '${q.value}'),
                row('IP address', entry.ipAddress ?? '-'),
                row('When', formatDhakaDateTime(entry.createdAt)),
              ],
            ).toList(),
          ),
        ),
      ],
    );
  }
}
