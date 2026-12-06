import 'package:flutter/material.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/discount_summary.dart';
import '../providers/discounts_providers.dart';

class DiscountsScreen extends StatelessWidget {
  const DiscountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<DiscountSummary>(
      provider: discountsControllerProvider,
      searchHint: 'Search name or coupon code',
      filters: [
        FilterSpec(
          key: 'active',
          label: 'State',
          options: {'true': 'Active', 'false': 'Inactive'},
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        title: item.name,
        subtitle:
            '${item.usePercentage ? '${item.discountPercentage}%' : formatTaka(item.discountAmount)} · Used ${item.timesUsed}×${item.couponCode == null ? '' : ' · ${item.couponCode}'}',

        trailing: StatusBadge(
          item.active ? 'Active' : 'Inactive',
          tone: item.active ? BadgeTone.success : BadgeTone.neutral,
        ),
      ),
    );
  }
}
