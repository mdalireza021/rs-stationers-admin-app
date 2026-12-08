import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../../exports/domain/entities/export_target.dart';
import '../../../exports/presentation/widgets/export_csv_button.dart';
import '../../domain/entities/order_summary.dart';
import '../providers/orders_providers.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PagedListScreen<OrderSummary>(
      provider: ordersControllerProvider,
      actions: [
        ExportCsvButton(
          target: ExportTarget.orders,
          params: () =>
              ref.read(ordersControllerProvider.notifier).currentParams,
        ),
      ],
      searchHint: 'Search order no., email or phone',
      filters: [
        FilterSpec(
          key: 'orderStatus',
          label: 'Status',
          options: {
            'Pending': 'Pending',
            'Processing': 'Processing',
            'Complete': 'Complete',
            'Cancelled': 'Cancelled',
          },
        ),
        FilterSpec(
          key: 'paymentStatus',
          label: 'Payment',
          options: {'Pending': 'Unpaid', 'Paid': 'Paid', 'Voided': 'Voided'},
        ),
        FilterSpec(
          key: 'shippingStatus',
          label: 'Shipping',
          options: {
            'NotYetShipped': 'Not shipped',
            'Shipped': 'Shipped',
            'Delivered': 'Delivered',
          },
        ),
      ],
      onRowTap: (o) => context.push('/orders/${o.orderId}'),
      columns: [
        TableColumnSpec.text<OrderSummary>(
          'Order',
          (o) => o.customOrderNumber,
          flex: 2,
          strong: true,
        ),
        TableColumnSpec.text<OrderSummary>(
          'Customer',
          (o) => o.customerName,
          flex: 3,
        ),
        TableColumnSpec.text<OrderSummary>(
          'Placed',
          (o) => formatDhakaDateTime(o.createdAt),
          flex: 3,
        ),
        TableColumnSpec.text<OrderSummary>(
          'Items',
          (o) => '${o.itemCount}',
          width: 64,
          numeric: true,
        ),
        TableColumnSpec.text<OrderSummary>(
          'Total',
          (o) => formatTaka(o.orderTotal),
          flex: 2,
          numeric: true,
        ),
        TableColumnSpec<OrderSummary>(
          'Status',
          (_, o) =>
              StatusBadge(o.orderStatus, tone: orderStatusTone(o.orderStatus)),
          flex: 2,
        ),
        TableColumnSpec<OrderSummary>(
          'Payment',
          (_, o) => StatusBadge(
            o.paymentStatus == 'Pending' ? 'Unpaid' : o.paymentStatus,
            tone: orderStatusTone(o.paymentStatus),
          ),
          flex: 2,
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        onTap: () => context.push('/orders/${item.orderId}'),
        title: '${item.customOrderNumber} · ${item.customerName}',
        subtitle:
            '${formatTaka(item.orderTotal)} · ${item.itemCount} items · ${formatDhakaDateTime(item.createdAt)}',

        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 4,
          children: [
            StatusBadge(
              item.orderStatus,
              tone: orderStatusTone(item.orderStatus),
            ),
            StatusBadge(
              item.paymentStatus == 'Pending' ? 'Unpaid' : item.paymentStatus,
              tone: orderStatusTone(item.paymentStatus),
            ),
          ],
        ),
      ),
    );
  }
}
