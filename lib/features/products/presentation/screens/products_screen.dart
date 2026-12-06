import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/product_summary.dart';
import '../providers/products_providers.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/products/new'),
        icon: const Icon(Icons.add),
        label: const Text('New product'),
      ),
      body: PagedListScreen<ProductSummary>(
        provider: productsControllerProvider,
        searchHint: 'Search name, SKU or slug',
        filters: [
          FilterSpec(
            key: 'published',
            label: 'State',
            options: {'true': 'Published', 'false': 'Hidden'},
          ),
        ],
        itemBuilder: (context, item) => ListCard(
          onTap: () => context.push('/products/${item.productId}'),
          title: item.name,
          subtitle:
              '${formatTaka(item.price)} · Stock ${item.stockQuantity}${item.hasCombinations ? ' (variants)' : ''}${item.sku == null ? '' : ' · ${item.sku}'}',

          trailing: StatusBadge(
            item.published ? 'Published' : 'Hidden',
            tone: item.published ? BadgeTone.success : BadgeTone.neutral,
          ),
        ),
      ),
    );
  }
}
