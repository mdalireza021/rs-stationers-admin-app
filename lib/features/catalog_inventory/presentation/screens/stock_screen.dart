import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/stock.dart';
import '../providers/inventory_providers.dart';

StatusBadge stockBadge(StockStatus s) => StatusBadge(
  s.label,
  tone: switch (s) {
    StockStatus.inStock => BadgeTone.success,
    StockStatus.lowStock => BadgeTone.warning,
    StockStatus.backorder => BadgeTone.info,
    StockStatus.outOfStock => BadgeTone.danger,
  },
);

class StockScreen extends StatelessWidget {
  const StockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Stock s) => context.push('/stock/${s.variantId}');
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/stock/adjust'),
        icon: const Icon(Icons.add),
        label: const Text('Adjust stock'),
      ),
      body: PagedListScreen<Stock>(
        provider: stockListProvider,
        searchHint: 'Search SKU',
        emptyMessage: 'No stock to show',
        actions: [
          IconButton(
            tooltip: 'Reservations',
            icon: const Icon(Icons.bookmark_outline_rounded),
            onPressed: () => context.push('/reservations'),
          ),
        ],
        filters: [
          const FilterSpec(
            key: 'view',
            label: 'Show',
            options: {'low': 'Needs restocking'},
          ),
          FilterSpec(
            key: 'status',
            label: 'Status',
            compact: true,
            options: {for (final s in StockStatus.values) s.code: s.label},
          ),
          const FilterSpec(
            key: 'sortBy',
            label: 'Sort by',
            compact: true,
            options: {'productName': 'Product', 'availableQty': 'Available'},
          ),
        ],
        onRowTap: open,
        columns: [
          TableColumnSpec.text<Stock>(
            'Product',
            (s) => s.productName,
            flex: 4,
            strong: true,
          ),
          TableColumnSpec.text<Stock>('SKU', (s) => s.sku, flex: 3),
          TableColumnSpec.text<Stock>('On hand', (s) => '${s.onHand}', flex: 2),
          TableColumnSpec.text<Stock>(
            'Reserved',
            (s) => '${s.reserved}',
            flex: 2,
          ),
          TableColumnSpec.text<Stock>(
            'Available',
            (s) => '${s.available}',
            flex: 2,
          ),
          TableColumnSpec<Stock>(
            'Status',
            (_, s) => stockBadge(s.status),
            flex: 2,
          ),
        ],
        itemBuilder: (context, s) => ListCard(
          onTap: () => open(s),
          title: s.productName,
          subtitle: '${s.sku} · ${s.available} available · ${s.onHand} on hand',
          trailing: stockBadge(s.status),
        ),
      ),
    );
  }
}
