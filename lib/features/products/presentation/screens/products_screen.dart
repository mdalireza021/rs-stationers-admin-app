import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../exports/domain/entities/export_target.dart';
import '../../../exports/presentation/widgets/export_csv_button.dart';
import '../../domain/entities/product_summary.dart';
import '../providers/products_providers.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = Breakpoints.isWide(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: wide
          ? null
          : FloatingActionButton.extended(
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
        onRowTap: (p) => context.push('/products/${p.productId}'),
        actions: [
          ExportCsvButton(
            target: ExportTarget.products,
            params: () =>
                ref.read(productsControllerProvider.notifier).currentParams,
          ),
          if (wide)
            FilledButton.icon(
              onPressed: () => context.push('/products/new'),
              icon: const Icon(Icons.add),
              label: const Text('New product'),
            ),
        ],
        columns: [
          TableColumnSpec.text<ProductSummary>(
            'Name',
            (p) => p.name,
            flex: 5,
            strong: true,
          ),
          TableColumnSpec.text<ProductSummary>(
            'SKU',
            (p) => p.sku ?? '—',
            flex: 2,
          ),
          TableColumnSpec.text<ProductSummary>(
            'Price',
            (p) => formatTaka(p.price),
            flex: 2,
            numeric: true,
          ),
          TableColumnSpec.text<ProductSummary>(
            'Stock',
            (p) => p.hasCombinations
                ? '${p.stockQuantity} (variants)'
                : '${p.stockQuantity}',
            flex: 2,
            numeric: true,
          ),
          TableColumnSpec<ProductSummary>(
            'State',
            (_, p) => StatusBadge(
              p.published ? 'Published' : 'Hidden',
              tone: p.published ? BadgeTone.success : BadgeTone.neutral,
            ),
            flex: 2,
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
