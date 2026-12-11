import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_attributes/domain/entities/attribute.dart';
import '../../../catalog_products/domain/entities/catalog_product.dart';
import '../../../catalog_products/presentation/providers/catalog_products_providers.dart';
import '../../domain/entities/variant.dart';
import '../providers/variants_providers.dart';

/// Choose options, preview the combinations, then save the ones to keep.
class VariantGeneratorScreen extends ConsumerStatefulWidget {
  const VariantGeneratorScreen({super.key, required this.productId});
  final int productId;

  @override
  ConsumerState<VariantGeneratorScreen> createState() =>
      _VariantGeneratorScreenState();
}

class _VariantGeneratorScreenState
    extends ConsumerState<VariantGeneratorScreen> {
  /// Chosen options by attribute, in the order the axes are sent.
  final Map<int, Set<int>> _chosen = {};
  final _prefix = TextEditingController();
  List<Combination>? _rows;
  final List<TextEditingController> _skus = [];
  final Set<int> _kept = {};
  Failure? _failure;
  bool _busy = false;

  @override
  void dispose() {
    _prefix.dispose();
    for (final c in _skus) {
      c.dispose();
    }
    super.dispose();
  }

  /// A changed choice makes the preview stale.
  void _changed(VoidCallback change) => setState(() {
    change();
    _rows = null;
  });

  Map<int, List<int>> _axes(List<int> order) => {
    for (final id in order)
      if (_chosen[id]?.isNotEmpty ?? false) id: [..._chosen[id]!],
  };

  Future<void> _preview(List<int> order) async {
    setState(() {
      _busy = true;
      _failure = null;
    });
    final r = await ref
        .read(variantsRepositoryProvider)
        .preview(
          widget.productId,
          _axes(order),
          skuPrefix: _prefix.text.trim().isEmpty ? null : _prefix.text.trim(),
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (r) {
        case Ok(:final value):
          for (final c in _skus) {
            c.dispose();
          }
          _rows = value;
          _skus
            ..clear()
            ..addAll([
              for (final row in value) TextEditingController(text: row.sku),
            ]);
          _kept
            ..clear()
            ..addAll([
              for (final (i, row) in value.indexed)
                if (!row.exists) i,
            ]);
        case Err(:final failure):
          _failure = failure;
      }
    });
  }

  Future<void> _generate(List<int> order, bool published) async {
    final rows = [
      for (final i in _kept)
        NewVariant(optionIds: _rows![i].optionIds, sku: _skus[i].text.trim()),
    ];
    if (rows.any((r) => r.sku.isEmpty)) {
      AppToast.error(context, 'Every kept row needs a SKU');
      return;
    }
    setState(() {
      _busy = true;
      _failure = null;
    });
    final r = await ref
        .read(variantsRepositoryProvider)
        .generate(
          widget.productId,
          _axes(order).keys.toList(),
          rows,
          // A published product takes new variants without a price only
          // while they are inactive.
          active: !published,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok(:final value):
        ref.invalidate(variantsProvider(widget.productId));
        ref.invalidate(variantAxesProvider(widget.productId));
        AppToast.success(context, '$value variants created');
        context.pop();
      case Err(:final failure):
        setState(() => _failure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final axes = ref.watch(variantAxesProvider(widget.productId));
    final attributes = ref.watch(productAttributesProvider(widget.productId));
    final published =
        ref
            .watch(catalogProductProvider(widget.productId))
            .valueOrNull
            ?.status ==
        ProductStatus.active;
    final error = axes.error ?? attributes.error;
    if (error != null || !axes.hasValue || !attributes.hasValue) {
      return Scaffold(
        appBar: AppBar(title: const Text('Generate variants')),
        body: error == null
            ? const FormSkeleton()
            : ErrorState(
                error: error,
                onRetry: () {
                  ref.invalidate(variantAxesProvider(widget.productId));
                  ref.invalidate(catalogProductProvider(widget.productId));
                },
              ),
      );
    }
    final available = {
      for (final a in attributes.requireValue)
        if (a.attribute.scope == AttributeScope.variantOption)
          a.attribute.id!: a.attribute,
    };
    // A product with axes only accepts those, in their order.
    final order = axes.requireValue.isEmpty
        ? available.keys.toList()
        : [for (final a in axes.requireValue) a.attributeId];
    final ready = _axes(order).isNotEmpty;
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(title: const Text('Generate variants')),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          if (_failure != null) FailureBanner(_failure!),
          if (available.isEmpty)
            const Text(
              'Assign a variant option attribute to the product\'s categories first.',
            ),
          for (final id in order)
            if (available[id] case final a?) ...[
              Text(a.name, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: Gap.sm),
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.xs,
                children: [
                  for (final o in a.options)
                    FilterChip(
                      label: Text(o.value),
                      selected: _chosen[id]?.contains(o.id) ?? false,
                      onSelected: (on) => _changed(() {
                        final set = _chosen.putIfAbsent(id, () => {});
                        on ? set.add(o.id!) : set.remove(o.id);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: Gap.md),
            ],
          TextField(
            controller: _prefix,
            onChanged: (_) => _changed(() {}),
            decoration: const InputDecoration(
              labelText: 'SKU prefix (optional)',
              helperText: 'Left blank, the product slug is used',
            ),
          ),
          const SizedBox(height: Gap.md),
          FilledButton.tonal(
            onPressed: _busy || !ready ? null : () => _preview(order),
            child: const Text('Preview'),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (rows != null) ...[
            const SizedBox(height: Gap.md),
            for (final (i, row) in rows.indexed)
              Row(
                children: [
                  Checkbox(
                    value: _kept.contains(i),
                    onChanged: row.exists
                        ? null
                        : (v) => setState(
                            () => v! ? _kept.add(i) : _kept.remove(i),
                          ),
                  ),
                  Expanded(child: Text(row.title)),
                  const SizedBox(width: Gap.sm),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
                      child: TextField(
                        controller: _skus[i],
                        enabled: !row.exists,
                        autocorrect: false,
                        decoration: InputDecoration(
                          labelText: row.exists ? 'Already exists' : 'SKU',
                          errorText:
                              row.skuTaken &&
                                  !row.exists &&
                                  _skus[i].text == row.sku
                              ? 'Used elsewhere, change it'
                              : null,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: Gap.md),
            FilledButton(
              onPressed: _busy || _kept.isEmpty
                  ? null
                  : () => _generate(order, published),
              child: Text('Create ${_kept.length} variants'),
            ),
          ],
        ],
      ),
    );
  }
}
