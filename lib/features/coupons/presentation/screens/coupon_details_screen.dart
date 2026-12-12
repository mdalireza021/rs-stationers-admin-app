import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/coupon.dart';
import '../providers/coupons_providers.dart';
import '../widgets/coupon_widgets.dart';

String _taka(String v) => formatTaka(num.tryParse(v), exact: true);
String _limit(int? v) => v == null ? 'Unlimited' : '$v';

/// One coupon: its settings, who it is for, its use and its history.
class CouponDetailsScreen extends ConsumerStatefulWidget {
  const CouponDetailsScreen({super.key, required this.couponId});
  final String couponId;

  @override
  ConsumerState<CouponDetailsScreen> createState() =>
      _CouponDetailsScreenState();
}

class _CouponDetailsScreenState extends ConsumerState<CouponDetailsScreen> {
  bool _busy = false;
  int _page = 1;

  String get _id => widget.couponId;

  /// Runs one change at a time; a second tap while it runs does nothing.
  Future<void> _change(
    Future<Result<Coupon>> Function() call,
    String success,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await runAction(context, call(), success: success);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) invalidateCoupons(ref, _id);
  }

  Future<void> _toggle(Coupon c) async {
    final activate = c.status != CouponStatus.active;
    final confirmed = await confirmDialog(
      context,
      title: activate ? 'Activate coupon' : 'Deactivate coupon',
      message: activate
          ? '"${c.code}" will work at checkout right away.'
          : '"${c.code}" will stop working at checkout. Orders already placed keep their discount.',
      confirm: activate ? 'Activate' : 'Deactivate',
      icon: activate ? Icons.check_circle_outline : Icons.pause_circle_outline,
    );
    if (!confirmed || !mounted) return;
    await _change(
      () => ref
          .read(couponsRepositoryProvider)
          .setStatus(
            _id,
            activate ? CouponStatus.active : CouponStatus.inactive,
          ),
      activate ? 'Coupon activated' : 'Coupon deactivated',
    );
  }

  Future<void> _archive(Coupon c) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Archive coupon',
      message:
          '"${c.code}" will stop working and cannot be used again. Its redemption history stays, and its code cannot be reused. This cannot be undone.',
      confirm: 'Archive',
      destructive: true,
      icon: Icons.archive_outlined,
    );
    if (!confirmed || !mounted) return;
    await _change(
      () => ref.read(couponsRepositoryProvider).archive(_id),
      'Coupon archived',
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(couponProvider(_id));
    final coupon = async.valueOrNull;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/coupons'),
        ),
        title: PageTitle(coupon?.code ?? 'Coupon', section: 'Coupons'),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
        actions: [
          if (coupon != null && !coupon.archived)
            PopupMenuButton<String>(
              enabled: !_busy,
              tooltip: 'Actions',
              onSelected: (a) => switch (a) {
                'edit' => context.push('/coupons/$_id/edit'),
                'toggle' => _toggle(coupon),
                _ => _archive(coupon),
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(
                    coupon.status == CouponStatus.active
                        ? 'Deactivate'
                        : 'Activate',
                  ),
                ),
                const PopupMenuItem(value: 'archive', child: Text('Archive')),
              ],
            ),
        ],
      ),
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const DetailSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(couponProvider(_id)),
        ),
        data: (c) => RefreshIndicator(
          onRefresh: () async {
            invalidateCoupons(ref, _id);
            await ref.read(couponProvider(_id).future);
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(Gap.md),
                children: [
                  _Header(coupon: c),
                  const SizedBox(height: Gap.sm),
                  _Configuration(coupon: c),
                  const SizedBox(height: Gap.sm),
                  _Eligibility(coupon: c),
                  const SizedBox(height: Gap.sm),
                  _Usage(coupon: c),
                  const SizedBox(height: Gap.sm),
                  _History(
                    couponId: _id,
                    page: _page,
                    onPage: (p) => setState(() => _page = p),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.coupon});
  final Coupon coupon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.xs,
              children: [
                couponStatusBadge(coupon.status),
                if (coupon.expired && !coupon.archived)
                  const StatusBadge('Expired', tone: BadgeTone.danger),
                if (coupon.isPublic)
                  const StatusBadge('Shown in the app', tone: BadgeTone.info),
              ],
            ),
            const SizedBox(height: Gap.sm),
            Text(coupon.name, style: t.textTheme.titleLarge),
            Text(coupon.discountLabel, style: t.textTheme.titleMedium),
            if ((coupon.description ?? '').isNotEmpty) ...[
              const SizedBox(height: Gap.sm),
              Text(coupon.description!),
            ],
          ],
        ),
      ),
    );
  }
}

class _Configuration extends StatelessWidget {
  const _Configuration({required this.coupon});
  final Coupon coupon;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    return InfoCard(
      title: 'Discount',
      rows: [
        ('Type', c.discountType.label),
        if (c.discountType != DiscountType.freeShipping)
          ('Value', c.discountLabel),
        ('Minimum order', _taka(c.minimumOrderAmount)),
        if (c.discountType == DiscountType.percentage)
          (
            'Maximum discount',
            c.maximumDiscountAmount == null
                ? 'No cap'
                : _taka(c.maximumDiscountAmount!),
          ),
        (
          'Starts',
          c.startsAt == null ? 'Right away' : formatDhakaDateTime(c.startsAt),
        ),
        (
          'Expires',
          c.expiresAt == null ? 'Never' : formatDhakaDateTime(c.expiresAt),
        ),
        ('Total uses', _limit(c.totalUsageLimit)),
        ('Uses per customer', _limit(c.perCustomerUsageLimit)),
        ('First order only', c.firstOrderOnly ? 'Yes' : 'No'),
      ],
    );
  }
}

class _Eligibility extends StatelessWidget {
  const _Eligibility({required this.coupon});
  final Coupon coupon;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    Widget chips(List<CouponTarget> items) => Wrap(
      spacing: Gap.xs,
      runSpacing: Gap.xs,
      children: [for (final t in items) Chip(label: Text(t.label))],
    );
    return InfoCard(
      title: 'Who and what it is for',
      rows: [
        ('Products', c.applicabilityScope.label),
        (
          'Customers',
          c.specificCustomers ? 'Chosen customers' : 'Every customer',
        ),
      ],
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (c.products.isNotEmpty) chips(c.products),
          if (c.categories.isNotEmpty) chips(c.categories),
          if (c.customers.isNotEmpty) ...[
            const SizedBox(height: Gap.xs),
            chips(c.customers),
          ],
        ],
      ),
    );
  }
}

class _Usage extends StatelessWidget {
  const _Usage({required this.coupon});
  final Coupon coupon;

  @override
  Widget build(BuildContext context) => InfoCard(
    title: 'Use',
    rows: [('In use', coupon.usageLabel)],
    footer: Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: () => context.push('/coupons/${coupon.id}/statistics'),
        icon: const Icon(Icons.bar_chart_rounded),
        label: const Text('Statistics'),
      ),
    ),
  );
}

class _History extends ConsumerWidget {
  const _History({
    required this.couponId,
    required this.page,
    required this.onPage,
  });
  final String couponId;
  final int page;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = couponRedemptionsProvider((id: couponId, page: page));
    final async = ref.watch(provider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Redemption history',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: Gap.sm),
            ...async.when(
              skipLoadingOnReload: true,
              loading: () => [const LinearProgressIndicator()],
              error: (e, _) => [
                ErrorState(error: e, onRetry: () => ref.invalidate(provider)),
              ],
              data: (p) => [
                if (p.items.isEmpty)
                  const EmptyState(
                    message: 'Not used yet',
                    icon: Icons.receipt_long_outlined,
                  ),
                for (final r in p.items)
                  ListCard(
                    onTap: () => context.push('/orders/${r.orderId}'),
                    title: '${r.orderNumber} · ${_taka(r.discountAmount)}',
                    subtitle: [
                      r.customerName.isEmpty ? 'Customer' : r.customerName,
                      formatDhakaDateTime(r.redeemedAt ?? r.reservedAt),
                      if (num.tryParse(r.shippingDiscountAmount) != 0)
                        'delivery ${_taka(r.shippingDiscountAmount)} off',
                    ].join(' · '),
                    trailing: StatusBadge(
                      redemptionStatusLabels[r.status] ?? r.status,
                      tone: redemptionTone(r.status),
                    ),
                  ),
                if (p.totalPages > 1)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Newer',
                        icon: const Icon(Icons.chevron_left_rounded),
                        onPressed: page > 1 ? () => onPage(page - 1) : null,
                      ),
                      Text('$page of ${p.totalPages}'),
                      IconButton(
                        tooltip: 'Older',
                        icon: const Icon(Icons.chevron_right_rounded),
                        onPressed: p.hasMore ? () => onPage(page + 1) : null,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
