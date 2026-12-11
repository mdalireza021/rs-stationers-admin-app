import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../domain/entities/coupon.dart';
import '../providers/coupons_providers.dart';
import '../widgets/coupon_widgets.dart';

String expiryLabel(Coupon c) =>
    c.expiresAt == null ? 'No expiry' : formatDhakaDate(c.expiresAt);

/// The coupon list.
class CouponsScreen extends StatelessWidget {
  const CouponsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Coupon c) => context.push('/coupons/${c.id}');
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/coupons/new'),
        icon: const Icon(Icons.add),
        label: const Text('New coupon'),
      ),
      body: PagedListScreen<Coupon>(
        provider: couponsListProvider,
        searchHint: 'Search by code or name',
        emptyMessage: 'No coupons found',
        emptyIcon: Icons.local_offer_outlined,
        filters: const [
          FilterSpec(
            key: 'status',
            label: 'Status',
            options: {
              CouponStatus.draft: 'Draft',
              CouponStatus.active: 'Active',
              CouponStatus.inactive: 'Inactive',
              CouponStatus.archived: 'Archived',
            },
          ),
          FilterSpec(
            key: 'validity',
            label: 'Dates',
            options: {
              'UPCOMING': 'Upcoming',
              'CURRENT': 'Running',
              'EXPIRED': 'Expired',
            },
          ),
        ],
        onRowTap: open,
        columns: [
          TableColumnSpec.text<Coupon>(
            'Code',
            (c) => c.code,
            flex: 3,
            strong: true,
          ),
          TableColumnSpec.text<Coupon>('Name', (c) => c.name, flex: 4),
          TableColumnSpec.text<Coupon>(
            'Discount',
            (c) => c.discountLabel,
            flex: 3,
          ),
          TableColumnSpec<Coupon>(
            'Status',
            (_, c) => couponStatusBadge(c.status),
            flex: 2,
          ),
          TableColumnSpec.text<Coupon>('Expires', expiryLabel, flex: 3),
          TableColumnSpec.text<Coupon>('Used', (c) => c.usageLabel, flex: 2),
        ],
        itemBuilder: (context, c) => ListCard(
          onTap: () => open(c),
          title: '${c.code} · ${c.discountLabel}',
          subtitle: [
            c.name,
            'Expires ${expiryLabel(c)}',
            'Used ${c.usageLabel}',
          ].join('\n'),
          trailing: couponStatusBadge(c.status),
        ),
      ),
    );
  }
}
