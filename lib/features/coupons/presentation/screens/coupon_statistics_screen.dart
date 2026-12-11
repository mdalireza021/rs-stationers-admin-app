import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/coupon.dart';
import '../providers/coupons_providers.dart';

/// What the server says about a coupon's use. Nothing here is worked out in
/// the app.
class CouponStatisticsScreen extends ConsumerWidget {
  const CouponStatisticsScreen({super.key, required this.couponId});
  final String couponId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coupon = ref.watch(couponProvider(couponId)).valueOrNull;
    final stats = ref.watch(couponStatisticsProvider(couponId));
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go('/coupons/$couponId'),
        ),
        title: PageTitle(coupon?.code ?? 'Statistics', section: 'Coupons'),
      ),
      body: stats.when(
        skipLoadingOnReload: true,
        loading: () => const DetailSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(couponStatisticsProvider(couponId)),
        ),
        data: (s) => RefreshIndicator(
          onRefresh: () async =>
              ref.refresh(couponStatisticsProvider(couponId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(Gap.md),
            children: [_Cards(stats: s)],
          ),
        ),
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards({required this.stats});
  final CouponStatistics stats;

  @override
  Widget build(BuildContext context) {
    String taka(String v) => formatTaka(num.tryParse(v), exact: true);
    final s = stats;
    final cards = [
      KpiCard(
        label: 'Total redemptions',
        value: '${s.redeemed}',
        icon: Icons.check_circle_outline,
        caption: s.lastRedeemedAt == null
            ? 'Not redeemed yet'
            : 'Last ${formatDhakaDateTime(s.lastRedeemedAt)}',
      ),
      KpiCard(
        label: 'Remaining capacity',
        value: s.remainingUses == null ? 'Unlimited' : '${s.remainingUses}',
        icon: Icons.inventory_outlined,
        caption: s.totalUsageLimit == null
            ? null
            : '${s.usageCount} of ${s.totalUsageLimit} in use',
      ),
      KpiCard(
        label: 'Discount granted',
        value: taka(s.redeemedDiscountTotal),
        icon: Icons.sell_outlined,
        caption: 'Delivery discount ${taka(s.redeemedShippingDiscountTotal)}',
      ),
      KpiCard(
        label: 'Active reservations',
        value: '${s.reserved}',
        icon: Icons.hourglass_bottom_rounded,
        caption:
            'Held ${taka(s.reservedDiscountTotal)} + delivery ${taka(s.reservedShippingDiscountTotal)}',
      ),
      KpiCard(
        label: 'Released reservations',
        value: '${s.released}',
        icon: Icons.undo_rounded,
        caption: 'Order cancelled or returned',
      ),
      KpiCard(
        label: 'Expired reservations',
        value: '${s.expired}',
        icon: Icons.timer_off_outlined,
      ),
      KpiCard(
        label: 'Customers',
        value: '${s.customerCount}',
        icon: Icons.people_outline,
        caption: 'Using it now',
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 560 ? 2 : 1);
        final width = (c.maxWidth - Gap.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }
}
