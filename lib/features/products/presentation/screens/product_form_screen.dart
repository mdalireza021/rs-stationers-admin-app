import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../categories/presentation/providers/categories_providers.dart';
import '../../../manufacturers/presentation/providers/manufacturers_providers.dart';
import '../../domain/entities/product_detail.dart';
import '../../domain/usecases/product_use_cases.dart';
import '../providers/products_providers.dart';
import 'variants_editor_screen.dart';

/// Creates a product ([productId] null) or edits one.
class ProductFormScreen extends ConsumerWidget {
  const ProductFormScreen({super.key, this.productId});
  final int? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = productId;
    if (id == null) return const _ProductForm();
    return ref
        .watch(productDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit product')),
            body: const SkeletonList(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit product')),
            body: ErrorState(
              error: e,
              onRetry: () => ref.invalidate(productDetailProvider(id)),
            ),
          ),
          data: (p) => _ProductForm(existing: p),
        );
  }
}

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm({this.existing});
  final ProductDetail? existing;

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm> {
  final _key = GlobalKey<FormState>();
  late final ProductInput _src =
      widget.existing?.input ?? const ProductInput(name: '', price: 0);
  late final _name = TextEditingController(text: _src.name);
  late final _seName = TextEditingController(text: _src.seName ?? '');
  late final _sku = TextEditingController(text: _src.sku ?? '');
  late final _price = TextEditingController(
    text: widget.existing == null ? '' : _fmt(_src.price),
  );
  late final _oldPrice = TextEditingController(
    text: _src.oldPrice == null ? '' : _fmt(_src.oldPrice!),
  );
  late final _short = TextEditingController(text: _src.shortDescription ?? '');
  late final _full = TextEditingController(text: _src.fullDescription ?? '');
  late final _minQty = TextEditingController(
    text: '${_src.orderMinimumQuantity}',
  );
  late final _maxQty = TextEditingController(
    text: '${_src.orderMaximumQuantity}',
  );
  late final _delivery = TextEditingController(text: _src.deliveryDate ?? '');
  late final _tags = TextEditingController(text: _src.tags.join(', '));
  late final _order = TextEditingController(text: '${_src.displayOrder}');
  late final _stock = TextEditingController(
    text: '${widget.existing?.stockQuantity ?? 0}',
  );
  late bool _disableBuy = _src.disableBuyButton;
  late bool _freeShipping = _src.isFreeShipping;
  late bool _home = _src.showOnHomepage;
  late bool _isNew = _src.markAsNew;
  late bool _published = widget.existing?.published ?? true;
  late List<int> _categories = [..._src.categoryIds];
  late List<int> _brands = [..._src.manufacturerIds];
  late List<ProductAttribute> _attributes = [..._src.catalog.attributes];
  late List<ProductCombination> _combinations = [..._src.catalog.combinations];
  bool _saving = false;
  Failure? _failure;

  bool get _editing => widget.existing != null;

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    for (final c in [
      _name,
      _seName,
      _sku,
      _price,
      _oldPrice,
      _short,
      _full,
      _minQty,
      _maxQty,
      _delivery,
      _tags,
      _order,
      _stock,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  ProductInput _build() => ProductInput(
    name: _name.text.trim(),
    seName: _text(_seName),
    sku: _text(_sku),
    price: double.parse(_price.text.trim()),
    oldPrice: double.tryParse(_oldPrice.text.trim()),
    shortDescription: _text(_short),
    fullDescription: _text(_full),
    orderMinimumQuantity: int.parse(_minQty.text.trim()),
    orderMaximumQuantity: int.parse(_maxQty.text.trim()),
    disableBuyButton: _disableBuy,
    isFreeShipping: _freeShipping,
    deliveryDate: _text(_delivery),
    categoryIds: _categories,
    manufacturerIds: _brands,
    tags: [
      for (final t in _tags.text.split(','))
        if (t.trim().isNotEmpty) t.trim(),
    ],
    showOnHomepage: _home,
    markAsNew: _isNew,
    displayOrder: int.tryParse(_order.text.trim()) ?? 0,
    // Edits keep the stored stock and published state (changed separately).
    published: _editing ? null : _published,
    stockQuantity: _editing || _combinations.isNotEmpty
        ? null
        : int.tryParse(_stock.text.trim()) ?? 0,
    catalog: _src.catalog.copyWith(
      attributes: _attributes,
      combinations: _combinationsToSend(),
    ),
  );

  /// An unchanged stored variant leaves its stock out, so the server keeps
  /// the stock orders have taken since the form was opened.
  List<ProductCombination> _combinationsToSend() {
    final stored = {
      for (final c in _src.catalog.combinations) c.key: c.stockQuantity,
    };
    return [
      for (final c in _combinations)
        stored.containsKey(c.key) && stored[c.key] == c.stockQuantity
            ? ProductCombination(
                selections: c.selections,
                sku: c.sku,
                overriddenPrice: c.overriddenPrice,
                overriddenOldPrice: c.overriddenOldPrice,
                pictureId: c.pictureId,
              )
            : c,
    ];
  }

  Future<void> _editVariants() async {
    final r = await Navigator.of(context).push<VariantsResult>(
      MaterialPageRoute(
        builder: (_) => VariantsEditorScreen(
          attributes: _attributes,
          combinations: _combinations,
        ),
      ),
    );
    if (r == null) return;
    setState(() {
      _attributes = r.attributes;
      _combinations = r.combinations;
    });
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final r = await ref.read(saveProductUseCaseProvider)(
      SaveProductParams(_build(), id: widget.existing?.productId),
    );
    if (!mounted) return;
    switch (r) {
      case Ok():
        ref.invalidate(productsControllerProvider);
        if (_editing) {
          ref.invalidate(productDetailProvider(widget.existing!.productId));
        }
        _toast(_editing ? 'Product saved' : 'Product created');
        context.canPop() ? context.pop() : context.go('/products');
      case Err(:final failure):
        setState(() {
          _saving = false;
          _failure = failure;
        });
    }
  }

  /// Runs a one-off change on the stored product, then reloads it.
  Future<void> _quick(
    Future<Result<void>> Function() change,
    String done,
  ) async {
    setState(() => _saving = true);
    final r = await change();
    if (!mounted) return;
    setState(() => _saving = false);
    switch (r) {
      case Ok():
        ref.invalidate(productsControllerProvider);
        ref.invalidate(productDetailProvider(widget.existing!.productId));
        _toast(done);
      case Err(:final failure):
        _toast(
          failure.details.isEmpty ? failure.message : failure.details.join(' '),
        );
    }
  }

  Future<void> _delete() async {
    final p = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete product',
      message:
          '"${p.name}" leaves the store and the admin lists. Orders and carts keep their reference to it.',
      confirm: 'Delete',
    )) {
      return;
    }
    setState(() => _saving = true);
    final r = await ref.read(deleteProductUseCaseProvider)(p.productId);
    if (!mounted) return;
    switch (r) {
      case Ok():
        ref.invalidate(productsControllerProvider);
        _toast('Product deleted');
        context.go('/products');
      case Err(:final failure):
        setState(() => _saving = false);
        _toast(failure.message);
    }
  }

  Future<void> _pick({
    required String title,
    required Map<int, String> options,
    required List<int> selected,
    required void Function(List<int>) onDone,
  }) async {
    final chosen = {...selected};
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 360,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final e in options.entries)
                  CheckboxListTile(
                    dense: true,
                    value: chosen.contains(e.key),
                    title: Text(e.value),
                    onChanged: (v) => set(
                      () =>
                          v == true ? chosen.add(e.key) : chosen.remove(e.key),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) onDone(chosen.toList()..sort());
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  String? _intMin(String? v, int min) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null) return 'Whole number';
    return n < min ? 'At least $min' : null;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.existing;
    final cats = ref.watch(categoriesListProvider).value;
    final brands = ref.watch(manufacturersListProvider).value;
    final catNames = <int, String>{
      for (final c in cats ?? []) c.categoryId: c.name,
    };
    final brandNames = <int, String>{
      for (final b in brands ?? []) b.manufacturerId: b.name,
    };
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/products'),
        ),
        title: Text(_editing ? 'Edit product' : 'New product'),
        actions: [
          if (_editing)
            PopupMenuButton<String>(
              enabled: !_saving,
              onSelected: (v) {
                if (v == 'publish') {
                  final cur = widget.existing!;
                  _quick(
                    () => ref.read(setProductPublishedUseCaseProvider)(
                      SetProductPublishedParams(cur.productId, !cur.published),
                    ),
                    cur.published ? 'Product hidden' : 'Product published',
                  );
                } else {
                  _delete();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'publish',
                  child: Text(p!.published ? 'Hide from store' : 'Publish'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          Padding(
            padding: const EdgeInsets.only(right: Gap.sm),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _key,
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            if (_failure != null) _ErrorBanner(_failure!),
            if (_editing)
              Wrap(
                spacing: Gap.sm,
                children: [
                  StatusBadge(
                    p!.published ? 'Published' : 'Hidden',
                    tone: p.published ? BadgeTone.success : BadgeTone.neutral,
                  ),
                ],
              ),
            _Card('Basics', [
              TextFormField(
                controller: _name,
                maxLength: 400,
                decoration: const InputDecoration(labelText: 'Name *'),
                validator: _required,
              ),
              TextFormField(
                controller: _sku,
                decoration: const InputDecoration(labelText: 'SKU'),
              ),
              TextFormField(
                controller: _seName,
                decoration: InputDecoration(
                  labelText: 'URL slug',
                  helperText: _editing
                      ? 'Must be unused by any product, category or brand'
                      : 'Left blank, made from the name',
                ),
              ),
              TextFormField(
                controller: _short,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Short description',
                ),
              ),
              TextFormField(
                controller: _full,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Full description (HTML)',
                ),
              ),
            ]),
            _Card('Pricing and stock', [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Price (৳) *',
                      ),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        return n == null
                            ? 'Enter a number'
                            : (n < 0 ? 'Not below 0' : null);
                      },
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: TextFormField(
                      controller: _oldPrice,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Old price (৳)',
                      ),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return null;
                        final n = double.tryParse(t);
                        return n == null
                            ? 'Enter a number'
                            : (n < 0 ? 'Not below 0' : null);
                      },
                    ),
                  ),
                ],
              ),
              if (_combinations.isNotEmpty)
                Text(
                  'Stock is kept per variant (${_combinations.length} variants) and is not edited here.',
                  style: text.bodySmall,
                )
              else if (!_editing)
                TextFormField(
                  controller: _stock,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stock'),
                  validator: (v) => _intMin(v, 0),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _stock,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stock'),
                      ),
                    ),
                    const SizedBox(width: Gap.sm),
                    OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () {
                              final n = int.tryParse(_stock.text.trim());
                              if (n == null || n < 0) {
                                _toast('Stock must be 0 or more');
                                return;
                              }
                              _quick(
                                () => ref.read(setProductStockUseCaseProvider)(
                                  SetProductStockParams(
                                    widget.existing!.productId,
                                    n,
                                  ),
                                ),
                                'Stock updated',
                              );
                            },
                      child: const Text('Update stock'),
                    ),
                  ],
                ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _minQty,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Min per order',
                      ),
                      validator: (v) => _intMin(v, 1),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: TextFormField(
                      controller: _maxQty,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Max per order',
                      ),
                      validator: (v) {
                        final e = _intMin(v, 1);
                        if (e != null) return e;
                        final min = int.tryParse(_minQty.text.trim());
                        return min != null && int.parse(v!.trim()) < min
                            ? 'Not below min'
                            : null;
                      },
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: _delivery,
                decoration: const InputDecoration(
                  labelText: 'Delivery time',
                  hintText: '2-3 days',
                ),
              ),
            ]),
            _Card('Organisation', [
              _PickerRow(
                label: 'Categories',
                names: [for (final id in _categories) catNames[id] ?? '#$id'],
                loading: cats == null,
                onEdit: () => _pick(
                  title: 'Categories',
                  options: catNames,
                  selected: _categories,
                  onDone: (v) => setState(() => _categories = v),
                ),
              ),
              _PickerRow(
                label: 'Brands',
                names: [for (final id in _brands) brandNames[id] ?? '#$id'],
                loading: brands == null,
                onEdit: () => _pick(
                  title: 'Brands',
                  options: brandNames,
                  selected: _brands,
                  onDone: (v) => setState(() => _brands = v),
                ),
              ),
              TextFormField(
                controller: _tags,
                decoration: const InputDecoration(
                  labelText: 'Tags',
                  helperText: 'Separated by commas',
                ),
              ),
              TextFormField(
                controller: _order,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Display order'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? null : _intMin(v, 0),
              ),
            ]),
            _Card('Options', [
              if (!_editing)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Published'),
                  value: _published,
                  onChanged: (v) => setState(() => _published = v),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show on homepage'),
                value: _home,
                onChanged: (v) => setState(() => _home = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mark as new'),
                value: _isNew,
                onChanged: (v) => setState(() => _isNew = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Free shipping'),
                value: _freeShipping,
                onChanged: (v) => setState(() => _freeShipping = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Disable buy button'),
                value: _disableBuy,
                onChanged: (v) => setState(() => _disableBuy = v),
              ),
            ]),
            _Card('Variants', [
              Text(
                _attributes.isEmpty
                    ? 'No attributes or variants. Add them for choices like size or colour.'
                    : '${_attributes.length} attribute(s) · ${_combinations.length} variant(s)',
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _editVariants,
                  icon: const Icon(Icons.tune),
                  label: const Text('Edit variants'),
                ),
              ),
              Text(
                'Changes are saved with the product. '
                '${_src.catalog.pictures.length} picture(s) and ${_src.catalog.specifications.length} specification(s) are kept unchanged.',
                style: text.bodySmall,
              ),
            ]),
            const SizedBox(height: Gap.xl),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.failure);
  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: Gap.md),
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: s.errorContainer,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            failure.message,
            style: TextStyle(
              color: s.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final d in failure.details)
            Text('• $d', style: TextStyle(color: s.onErrorContainer)),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Gap.md),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Gap.sm,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.label,
    required this.names,
    required this.loading,
    required this.onEdit,
  });
  final String label;
  final List<String> names;
  final bool loading;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: Gap.xs),
            if (names.isEmpty)
              Text(loading ? 'Loading…' : 'None')
            else
              Wrap(
                spacing: Gap.xs,
                runSpacing: Gap.xs,
                children: [for (final n in names) Chip(label: Text(n))],
              ),
          ],
        ),
      ),
      TextButton(
        onPressed: loading ? null : onEdit,
        child: const Text('Change'),
      ),
    ],
  );
}
