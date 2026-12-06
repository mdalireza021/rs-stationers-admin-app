import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/order_summary.dart';
import '../providers/orders_providers.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<OrderSummary>(
      provider: ordersControllerProvider,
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
