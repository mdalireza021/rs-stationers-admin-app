import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/shipping_method.dart';
import '../providers/shipping_providers.dart';
import '../widgets/charge_dialog.dart';
import '../widgets/charge_format.dart';
import '../widgets/shipping_method_dialog.dart';

/// One shipping method: its charge, districts and price history.
class ShippingMethodScreen extends ConsumerWidget {
  const ShippingMethodScreen({super.key, required this.methodId});
  final int methodId;

  Future<void> _archive(
    BuildContext context,
    WidgetRef ref,
    ShippingMethod m,
  ) async {
    if (!await confirmDialog(
      context,
      title: 'Archive ${m.name}?',
      message:
          'This is permanent: an archived method cannot be edited or '
          'reactivated. Orders and price history are kept.',
      confirm: 'Archive',
      destructive: true,
    )) {
      return;
    }
    final r = await ref.read(archiveShippingMethodUseCaseProvider)(
      m.shippingMethodId,
    );
    if (!context.mounted) return;
    invalidateShipping(ref);
    switch (r) {
      case Ok():
        AppToast.success(context, '${m.name} archived');
      case Err(:final failure):
        AppToast.error(
          context,
          [failure.message, ...failure.details].join('. '),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(shippingMethodProvider(methodId));
    final method = async.hasValue ? async.requireValue : null;
    final editable = method != null && !method.archived;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/shipping'),
        ),
        title: PageTitle(
          method?.name ?? 'Shipping method',
          section: 'Shipping',
        ),
        actions: [
          if (editable) ...[
            IconButton(
              tooltip: 'Edit',
              onPressed: () =>
                  showShippingMethodDialog(context, method: method),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Archive',
              onPressed: () => _archive(context, ref, method),
              icon: const Icon(Icons.archive_outlined),
            ),
          ],
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.detail),
          child: async.when(
            loading: () => const DetailSkeleton(rows: 6),
            error: (e, _) =>
                ErrorState(error: e, onRetry: () => invalidateShipping(ref)),
            data: (m) => RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(priceHistoryProvider(methodId));
                final _ = await ref.refresh(
                  shippingMethodProvider(methodId).future,
                );
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(Gap.md),
                children: _content(context, ref, m),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, WidgetRef ref, ShippingMethod m) {
    final text = Theme.of(context).textTheme;
    final history = ref.watch(priceHistoryProvider(methodId));
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (m.archived)
                StatusBadge('Archived ${formatDhakaDate(m.archivedAt)}')
              else
                StatusBadge(
                  m.active ? 'Active' : 'Inactive',
                  tone: m.active ? BadgeTone.success : BadgeTone.warning,
                ),
              const SizedBox(height: Gap.sm),
              Text(formatCharge(m.charge), style: text.headlineSmall),
              Text('Price version ${m.priceVersion}', style: text.bodySmall),
              if (m.description != null) ...[
                const SizedBox(height: Gap.sm),
                Text(m.description!),
              ],
              if (!m.active && !m.archived && m.districtCount > 0) ...[
                const SizedBox(height: Gap.sm),
                Text(
                  'Customers in its districts cannot check out.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (!m.archived) ...[
                const SizedBox(height: Gap.sm),
                FilledButton.tonal(
                  onPressed: () =>
                      showChangeChargeDialog(context, methodId: methodId),
                  child: const Text('Change charge'),
                ),
              ],
            ],
          ),
        ),
      ),
      if (!m.archived) ...[
        const SizedBox(height: Gap.sm),
        ListCard(
          title: formatDistrictCount(m.districtCount),
          subtitle: m.districtCount == 0
              ? 'Delivers nowhere until districts are assigned.'
              : 'Delivered by this method',
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(
            m.districtCount == 0
                ? '/shipping/districts'
                : '/shipping/districts?method=$methodId',
          ),
        ),
      ],
      const SizedBox(height: Gap.lg),
      Text('Price history', style: text.titleMedium),
      const SizedBox(height: Gap.sm),
      ...history.when(
        loading: () => const [Center(child: CircularProgressIndicator())],
        error: (e, _) => [
          ErrorState(
            error: e,
            onRetry: () => ref.invalidate(priceHistoryProvider(methodId)),
          ),
        ],
        data: (changes) => [
          for (final c in changes)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.xs),
              child: ListCard(
                title: c.previousCharge == null
                    ? 'Started at ${formatCharge(c.charge)}'
                    : '${formatCharge(c.previousCharge!)} → '
                          '${formatCharge(c.charge)}',
                subtitle:
                    '${formatDhakaDateTime(c.createdAt)} · '
                    '${c.changedByCustomerId == null ? 'Setup' : 'Administrator #${c.changedByCustomerId}'}',
                trailing: Text('v${c.priceVersion}', style: text.bodySmall),
              ),
            ),
        ],
      ),
    ];
  }
}
