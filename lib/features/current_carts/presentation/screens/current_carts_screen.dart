import 'package:material_ui/material_ui.dart';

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
      columns: [
        TableColumnSpec.text<CartSummary>(
          'Owner',
          (c) =>
              c.customerName ??
              c.customerEmail ??
              'Guest ${c.deviceIdHint ?? ''}',
          flex: 4,
          strong: true,
        ),
        TableColumnSpec<CartSummary>(
          'Type',
          (_, c) => StatusBadge(c.ownerType == 'guest' ? 'Guest' : 'Customer'),
          flex: 2,
        ),
        TableColumnSpec.text<CartSummary>(
          'Items',
          (c) => '${c.totalQuantity}',
          width: 72,
          numeric: true,
        ),
        TableColumnSpec.text<CartSummary>(
          'Subtotal',
          (c) => formatTaka(c.subTotal),
          flex: 2,
          numeric: true,
        ),
        TableColumnSpec.text<CartSummary>(
          'Updated',
          (c) => formatDhakaDateTime(c.updatedAt),
          flex: 3,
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
