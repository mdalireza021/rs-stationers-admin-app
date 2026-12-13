import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/dashboard.dart';
import '../providers/reports_providers.dart';
import '../../../shipping/presentation/providers/shipping_providers.dart';
import '../../../shipping/presentation/widgets/unmapped_districts_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(dashboardProvider);
    return async.when(
      loading: () => const KpiSkeleton(),
      error: (e, _) => ErrorState(
        error: e,
        onRetry: () => ref.invalidate(dashboardProvider),
      ),
      data: (d) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(unmappedDistrictsProvider);
          return ref.refresh(dashboardProvider.future);
        },
        child: _Body(d),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.d);
  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final tiles = [
      KpiCard(
        label: "Today's orders",
        value: '${d.today.orderCount}',
        caption: formatTaka(d.today.orderTotal),
        icon: Icons.receipt_long_outlined,
      ),
      KpiCard(
        label: 'Pending',
        value: '${d.pendingOrders}',
        caption: 'Not started',
        icon: Icons.hourglass_empty,
      ),
      KpiCard(
        label: 'Unpaid',
        value: '${d.unpaidOrders}',
        caption: 'Awaiting payment',
        icon: Icons.payments_outlined,
      ),
      KpiCard(
        label: 'Not shipped',
        value: '${d.notYetShippedOrders}',
        caption: 'To dispatch',
        icon: Icons.local_shipping_outlined,
      ),
      KpiCard(
        label: 'New customers',
        value: '${d.newCustomersToday}',
        caption: 'Today',
        icon: Icons.person_add_alt_outlined,
      ),
      KpiCard(
        label: 'Low stock',
        value: '${d.lowStockProducts}',
        caption: 'At most ${d.lowStockThreshold} left',
        icon: Icons.inventory_2_outlined,
      ),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(Gap.md),
          children: [
            const UnmappedDistrictsCard(),
            LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth >= 560 ? 3 : 2;
                final w = (c.maxWidth - Gap.md * (cols - 1)) / cols;
                return Wrap(
                  spacing: Gap.md,
                  runSpacing: Gap.md,
                  children: [
                    for (final k in tiles) SizedBox(width: w, child: k),
                  ],
                );
              },
            ),
            const SizedBox(height: Gap.lg),
            Row(
              children: [
                Expanded(
                  child: Text('Latest orders', style: t.textTheme.titleMedium),
                ),
                TextButton(
                  onPressed: () => context.go('/orders'),
                  child: const Text('View all'),
                ),
              ],
            ),
            const SizedBox(height: Gap.sm),
            if (d.latestOrders.isEmpty)
              const Padding(
                padding: EdgeInsets.all(Gap.lg),
                child: EmptyState(message: 'No orders yet'),
              )
            else
              for (final o in d.latestOrders)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: ListCard(
                    title: '${o.customOrderNumber} · ${o.customerName}',
                    subtitle:
                        '${formatTaka(o.orderTotal)} · ${formatDhakaDateTime(o.createdAt)}',
                    trailing: StatusBadge(
                      o.orderStatus,
                      tone: orderStatusTone(o.orderStatus),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
