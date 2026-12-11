import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/stock.dart';
import '../providers/inventory_providers.dart';

class ReservationsScreen extends StatelessWidget {
  const ReservationsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reservations')),
    body: PagedListScreen<Reservation>(
      provider: reservationsListProvider,
      emptyMessage: 'No reservations',
      filters: const [
        FilterSpec(
          key: 'status',
          label: 'Status',
          options: {
            'PENDING': 'Pending',
            'CONFIRMED': 'Confirmed',
            'CONSUMED': 'Consumed',
            'RELEASED': 'Released',
            'EXPIRED': 'Expired',
          },
        ),
      ],
      itemBuilder: (context, r) => ListCard(
        onTap: () => context.push('/reservations/${r.id}'),
        title: r.orderId == null ? 'Reservation ${r.id}' : 'Order ${r.orderId}',
        subtitle:
            '${r.items.map((i) => '${i.quantity} × ${i.sku}').join(', ')} · '
            '${formatDhakaDateTime(r.createdAt)}',
        trailing: StatusBadge(r.status),
      ),
    ),
  );
}

class ReservationScreen extends ConsumerWidget {
  const ReservationScreen({super.key, required this.id});
  final int id;

  Future<void> _release(BuildContext context, WidgetRef ref) async {
    if (!await confirmDialog(
      context,
      title: 'Release reservation',
      message: 'The held stock becomes available to buy again.',
      confirm: 'Release',
      destructive: true,
    )) {
      return;
    }
    if (!context.mounted) return;
    await runAction(
      context,
      ref.read(inventoryRepositoryProvider).release(id),
      success: 'Reservation released',
    );
    if (!context.mounted) return;
    ref.invalidate(reservationProvider(id));
    ref.invalidate(reservationsListProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text('Reservation $id')),
    body: ref
        .watch(reservationProvider(id))
        .when(
          skipLoadingOnReload: true,
          loading: () => const DetailSkeleton(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(reservationProvider(id)),
          ),
          data: (r) => ListView(
            padding: const EdgeInsets.all(Gap.md),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(r.status),
              ),
              const SizedBox(height: Gap.sm),
              Text('Made ${formatDhakaDateTime(r.createdAt)}'),
              if (r.expiresAt != null)
                Text('Expires ${formatDhakaDateTime(r.expiresAt)}'),
              const SizedBox(height: Gap.md),
              for (final i in r.items)
                ListCard(
                  title: i.sku,
                  subtitle: 'Quantity ${i.quantity}',
                  onTap: () => context.push('/stock/${i.variantId}'),
                ),
              const SizedBox(height: Gap.md),
              if (r.orderId != null)
                OutlinedButton(
                  onPressed: () => context.push('/orders/${r.orderId}'),
                  child: Text(
                    'Held for order ${r.orderId}: cancel or edit it there',
                  ),
                ),
              if (r.releasable)
                FilledButton(
                  onPressed: () => _release(context, ref),
                  child: const Text('Release'),
                ),
            ],
          ),
        ),
  );
}
