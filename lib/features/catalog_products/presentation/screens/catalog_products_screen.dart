import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_groups/domain/entities/catalog_group.dart';
import '../../../catalog_groups/presentation/providers/catalog_groups_providers.dart';
import '../../domain/entities/catalog_product.dart';
import '../providers/catalog_products_providers.dart';

StatusBadge productStatusBadge(ProductStatus s) => StatusBadge(
  s.label,
  tone: switch (s) {
    ProductStatus.active => BadgeTone.success,
    ProductStatus.draft => BadgeTone.warning,
    ProductStatus.archived => BadgeTone.neutral,
  },
);

String priceRange(CatalogProductSummary p) {
  if (p.minPrice == null) return 'No price';
  return p.minPrice == p.maxPrice || p.maxPrice == null
      ? '৳${p.minPrice}'
      : '৳${p.minPrice} – ৳${p.maxPrice}';
}

Widget _thumb(String? url) => SizedBox.square(
  dimension: 44,
  child: url == null
      ? const Icon(Icons.image_outlined)
      : ClipRRect(
          borderRadius: BorderRadius.circular(Radii.sm),
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
          ),
        ),
);

class CatalogProductsScreen extends ConsumerWidget {
  const CatalogProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    FilterSpec groupFilter(GroupKind kind, String key) => FilterSpec(
      key: key,
      label: kind.label,
      compact: true,
      options: {
        for (final g
            in ref.watch(allCatalogGroupsProvider(kind)).valueOrNull ??
                const <CatalogGroup>[])
          '${g.id}': g.name,
      },
    );
    void open(CatalogProductSummary p) => context.push('/products/${p.id}');
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/products/new'),
        icon: const Icon(Icons.add),
        label: const Text('New product'),
      ),
      body: PagedListScreen<CatalogProductSummary>(
        provider: catalogProductsListProvider,
        searchHint: 'Search name, SKU or barcode',
        emptyMessage: 'No products yet',
        filters: [
          FilterSpec(
            key: 'status',
            label: 'Status',
            options: {for (final s in ProductStatus.values) s.code: s.label},
          ),
          FilterSpec(
            key: 'productType',
            label: 'Type',
            compact: true,
            options: {for (final t in ProductType.values) t.code: t.label},
          ),
          groupFilter(GroupKind.brand, 'brandId'),
          groupFilter(GroupKind.category, 'categoryId'),
          const FilterSpec(
            key: 'sortBy',
            label: 'Sort by',
            compact: true,
            options: {
              'updatedAt': 'Last updated',
              'name': 'Name',
              'displayOrder': 'Display order',
            },
          ),
        ],
        onRowTap: open,
        columns: [
          TableColumnSpec<CatalogProductSummary>(
            'Image',
            (_, p) => _thumb(p.imageUrl),
            flex: 1,
          ),
          TableColumnSpec.text<CatalogProductSummary>(
            'Name',
            (p) => p.name,
            flex: 5,
            strong: true,
          ),
          TableColumnSpec.text<CatalogProductSummary>(
            'Category',
            (p) => p.categoryName ?? '—',
            flex: 3,
          ),
          TableColumnSpec.text<CatalogProductSummary>(
            'Price',
            priceRange,
            flex: 3,
          ),
          TableColumnSpec.text<CatalogProductSummary>(
            'Available',
            (p) => '${p.availableQty}',
            flex: 2,
          ),
          TableColumnSpec<CatalogProductSummary>(
            'Status',
            (_, p) => productStatusBadge(p.status),
            flex: 2,
          ),
        ],
        itemBuilder: (context, p) => ListCard(
          onTap: () => open(p),
          leading: _thumb(p.imageUrl),
          title: p.name,
          subtitle:
              '${priceRange(p)} · ${p.availableQty} available'
              '${p.variantCount > 1 ? ' · ${p.variantCount} variants' : ''}',
          trailing: productStatusBadge(p.status),
        ),
      ),
    );
  }
}
