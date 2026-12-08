import 'package:material_ui/material_ui.dart';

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
      columns: [
        TableColumnSpec.text<DiscountSummary>(
          'Name',
          (d) => d.name,
          flex: 4,
          strong: true,
        ),
        TableColumnSpec.text<DiscountSummary>(
          'Coupon',
          (d) => d.couponCode ?? '—',
          flex: 2,
        ),
        TableColumnSpec.text<DiscountSummary>(
          'Discount',
          (d) => d.usePercentage
              ? '${d.discountPercentage}%'
              : formatTaka(d.discountAmount),
          flex: 2,
          numeric: true,
        ),
        TableColumnSpec.text<DiscountSummary>(
          'Used',
          (d) => '${d.timesUsed}×',
          width: 72,
          numeric: true,
        ),
        TableColumnSpec<DiscountSummary>(
          'State',
          (_, d) => StatusBadge(
            d.active ? 'Active' : 'Inactive',
            tone: d.active ? BadgeTone.success : BadgeTone.neutral,
          ),
          flex: 2,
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
