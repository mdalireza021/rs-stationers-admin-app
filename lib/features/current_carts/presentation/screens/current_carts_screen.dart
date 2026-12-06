import 'package:flutter/material.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/cart_summary.dart';
import '../providers/current_carts_providers.dart';

class CurrentCartsScreen extends StatelessWidget {
  const CurrentCartsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<CartSummary>(
      provider: currentCartsControllerProvider,
      filters: [
        FilterSpec(
          key: 'shoppingCartType',
          label: 'Type',
          options: {'ShoppingCart': 'Carts', 'Wishlist': 'Wishlists'},
          required: true,
        ),
        FilterSpec(
          key: 'ownerType',
          label: 'Owner',
          options: {'customer': 'Customers', 'guest': 'Guests'},
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        title:
            item.customerName ??
            item.customerEmail ??
            'Guest ${item.deviceIdHint ?? ''}',
        subtitle:
            '${item.totalQuantity} items · ${formatTaka(item.subTotal)} · ${formatDhakaDateTime(item.updatedAt)}',

        trailing: StatusBadge(
          item.ownerType == 'guest' ? 'Guest' : 'Customer',
          tone: BadgeTone.neutral,
        ),
      ),
    );
  }
}
