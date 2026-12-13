import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/bulk_run.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/theme.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/typography.dart';
import '../../../../core/ui/widgets.dart';
import '../../../categories/presentation/providers/categories_providers.dart';
import '../../../exports/domain/entities/export_target.dart';
import '../../../exports/presentation/widgets/export_csv_button.dart';
import '../../../manufacturers/presentation/providers/manufacturers_providers.dart';
import '../../domain/entities/product_summary.dart';
import '../../domain/usecases/product_use_cases.dart';
import '../providers/products_providers.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = Breakpoints.isWide(context);
    final cats = ref.watch(categoriesListProvider).valueOrNull ?? const [];
    final brands = ref.watch(manufacturersListProvider).valueOrNull ?? const [];
    final catNames = {for (final c in cats) c.categoryId: c.name};

    void reload() => ref.read(productsControllerProvider.notifier).reload();

    Future<void> setPublished(List<ProductSummary> rows, bool published) async {
      final changing = rows.where((p) => p.published != published).toList();
      if (changing.isEmpty) return;
      await runBulk<ProductSummary>(
        context,
        title: published ? 'Publishing' : 'Hiding',
        items: changing,
        name: (p) => p.name,
        action: (p) => ref.read(setProductPublishedUseCaseProvider)(
          SetProductPublishedParams(p.productId, published),
        ),
        done: published ? 'Published' : 'Hidden',
      );
      reload();
    }

    Future<void> delete(List<ProductSummary> rows) async {
      if (!await confirmDialog(
        context,
        title: 'Delete ${rows.length} product(s)',
        message: 'They leave the store and the admin lists. Orders and carts keep their reference to them.',
        confirm: 'Delete',
        destructive: true,
        icon: Icons.delete_outline_rounded,
      )) {
        return;
      }
      if (!context.mounted) return;
      await runBulk<ProductSummary>(
        context,
        title: 'Deleting',
        items: rows,
        name: (p) => p.name,
        action: (p) => ref.read(deleteProductUseCaseProvider)(p.productId),
        done: 'Deleted',
      );
      reload();
    }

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
          const FilterSpec(
            key: 'published',
            label: 'State',
            options: {'true': 'Published', 'false': 'Hidden'},
            compact: true,
          ),
          if (cats.isNotEmpty)
            FilterSpec(
              key: 'categoryId',
              label: 'Category',
              options: {for (final c in cats) '${c.categoryId}': c.name},
              compact: true,
            ),
          if (brands.isNotEmpty)
            FilterSpec(
              key: 'manufacturerId',
              label: 'Brand',
              options: {for (final b in brands) '${b.manufacturerId}': b.name},
              compact: true,
            ),
        ],
        onRowTap: (p) => context.push('/products/${p.productId}'),
        selection: RowSelection(
          id: (p) => p.productId,
          actions: [
            BulkAction(
              'Publish',
              (rows) => setPublished(rows, true),
              icon: Icons.visibility_outlined,
            ),
            BulkAction(
              'Hide',
              (rows) => setPublished(rows, false),
              icon: Icons.visibility_off_outlined,
            ),
            BulkAction(
              'Delete',
              delete,
              icon: Icons.delete_outline_rounded,
              destructive: true,
            ),
          ],
        ),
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
          TableColumnSpec<ProductSummary>(
            'Product',
            (context, p) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  p.sku ?? '/${p.seName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            flex: 5,
          ),
          TableColumnSpec.text<ProductSummary>(
            'Price',
            (p) => formatTaka(p.price),
            flex: 2,
            numeric: true,
          ),
          TableColumnSpec<ProductSummary>(
            'Stock',
            (context, p) => _StockCell(product: p, onSaved: reload),
            flex: 2,
            numeric: true,
          ),
          TableColumnSpec<ProductSummary>(
            'Published',
            (context, p) => _PublishedCell(product: p, onSaved: reload),
            width: 150,
          ),
          TableColumnSpec.text<ProductSummary>(
            'Categories',
            (p) => p.categoryIds.isEmpty
                ? '—'
                : p.categoryIds.map((id) => catNames[id] ?? '#$id').join(', '),
            flex: 3,
            hideable: true,
          ),
          TableColumnSpec.text<ProductSummary>(
            'Updated',
            (p) => p.updatedAt == null ? '—' : formatDhakaDateTime(p.updatedAt),
            flex: 2,
            hideable: true,
          ),
        ],
        itemBuilder: (context, item) => ListCard(
          onTap: () => context.push('/products/${item.productId}'),
          title: item.name,
          subtitle:
              '${formatTaka(item.price)} · ${_stockText(item)}${item.sku == null ? '' : ' · ${item.sku}'}',
          trailing: StatusBadge(
            item.published ? 'Published' : 'Hidden',
            tone: item.published ? BadgeTone.success : BadgeTone.neutral,
          ),
        ),
      ),
    );
  }
}

String _stockText(ProductSummary p) {
  if (p.stockQuantity == 0) return 'Out of stock';
  return p.hasCombinations
      ? '${p.stockQuantity} in variants'
      : '${p.stockQuantity} in stock';
}

/// The stock, coloured when low; a product without variants can be edited in
/// place. Variant stock is edited in the product's variants.
class _StockCell extends ConsumerWidget {
  const _StockCell({required this.product, required this.onSaved});
  final ProductSummary product;
  final VoidCallback onSaved;

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final n = await showDialog<int>(
      context: context,
      builder: (_) => _StockDialog(product: product),
    );
    if (n == null || !context.mounted) return;
    final r = await ref.read(setProductStockUseCaseProvider)(
      SetProductStockParams(product.productId, n),
    );
    if (!context.mounted) return;
    switch (r) {
      case Ok():
        AppToast.success(context, 'Stock of ${product.name}: $n');
        onSaved();
      case Err(:final failure):
        AppToast.failure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final c = context.appColors;
    final n = product.stockQuantity;
    final color = n == 0
        ? t.colorScheme.error
        : n < 10
        ? c.warning
        : null;
    final label = Text(
      product.hasCombinations ? '$n · variants' : '$n',
      style: t.textTheme.bodyMedium?.tabular.copyWith(
        color: color,
        fontWeight: color == null ? null : FontWeight.w600,
      ),
    );
    if (product.hasCombinations) {
      return Tooltip(
        message: 'Edit stock per variant in the product',
        child: label,
      );
    }
    return TextButton(
      onPressed: () => _edit(context, ref),
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        foregroundColor: color ?? t.colorScheme.onSurface,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          label,
          const SizedBox(width: Gap.xs),
          Icon(
            Icons.edit_outlined,
            size: IconSizes.sm,
            semanticLabel: 'Edit stock',
          ),
        ],
      ),
    );
  }
}

class _StockDialog extends StatefulWidget {
  const _StockDialog({required this.product});
  final ProductSummary product;

  @override
  State<_StockDialog> createState() => _StockDialogState();
}

class _StockDialogState extends State<_StockDialog> {
  late final _c = TextEditingController(text: '${widget.product.stockQuantity}')
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: '${widget.product.stockQuantity}'.length,
    );
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _done() {
    final n = int.tryParse(_c.text.trim());
    if (n == null || n < 0) {
      setState(() => _error = 'A whole number, 0 or more');
      return;
    }
    Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Set stock'),
    content: SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.product.name),
          const SizedBox(height: Gap.md),
          TextField(
            controller: _c,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Stock quantity',
              errorText: _error,
            ),
            onSubmitted: (_) => _done(),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _done, child: const Text('Save')),
    ],
  );
}

class _PublishedCell extends ConsumerStatefulWidget {
  const _PublishedCell({required this.product, required this.onSaved});
  final ProductSummary product;
  final VoidCallback onSaved;

  @override
  ConsumerState<_PublishedCell> createState() => _PublishedCellState();
}

class _PublishedCellState extends ConsumerState<_PublishedCell> {
  /// Shown while the change is being saved.
  bool? _pending;

  Future<void> _set(bool v) async {
    setState(() => _pending = v);
    final r = await ref.read(setProductPublishedUseCaseProvider)(
      SetProductPublishedParams(widget.product.productId, v),
    );
    if (!mounted) return;
    setState(() => _pending = null);
    switch (r) {
      case Ok():
        AppToast.success(
          context,
          v
              ? '${widget.product.name} published'
              : '${widget.product.name} hidden',
        );
        widget.onSaved();
      case Err(:final failure):
        AppToast.failure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final on = _pending ?? widget.product.published;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(value: on, onChanged: _pending != null ? null : _set),
        const SizedBox(width: Gap.xs),
        Flexible(
          child: Text(
            on ? 'Live' : 'Hidden',
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
