import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../categories/presentation/providers/categories_providers.dart';
import '../../../manufacturers/presentation/providers/manufacturers_providers.dart';
import '../../domain/entities/product_detail.dart';
import '../../domain/usecases/product_use_cases.dart';
import '../providers/products_providers.dart';
import '../widgets/product_pictures_editor.dart';
import '../widgets/product_specs_editor.dart';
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
            body: const FormSkeleton(),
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

class _ProductFormState extends ConsumerState<_ProductForm>
    with FormSubmitMixin<_ProductForm> {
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

  /// The stock the server has. It is saved by its own button, not by Save.
  late String _storedStock = _stock.text;
  late bool _disableBuy = _src.disableBuyButton;
  late bool _freeShipping = _src.isFreeShipping;
  late bool _home = _src.showOnHomepage;
  late bool _isNew = _src.markAsNew;
  late bool _published = widget.existing?.published ?? true;
  late List<int> _categories = [..._src.categoryIds];
  late List<int> _brands = [..._src.manufacturerIds];
  late List<ProductAttribute> _attributes = [..._src.catalog.attributes];
  late List<ProductCombination> _combinations = [..._src.catalog.combinations];
  late List<ProductPicture> _pictures = [..._src.catalog.pictures]
    ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
  late List<ProductSpecification> _specs = [..._src.catalog.specifications];

  /// Where the section links jump to; kept so they survive rebuilds.
  final _navKeys = [for (var i = 0; i < 7; i++) GlobalKey()];
  bool get _editing => widget.existing != null;

  @override
  bool get dirty =>
      super.dirty || (_editing && _stock.text.trim() != _storedStock);

  @override
  String get fallbackLocation => '/products';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'seName',
    'sku',
    'price',
    'oldPrice',
    'shortDescription',
    'fullDescription',
    'orderMinimumQuantity',
    'orderMaximumQuantity',
    'deliveryDate',
    'tags',
    'displayOrder',
    'stockQuantity',
  ];

  void _set(VoidCallback change) {
    setState(change);
    markDirty();
  }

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
      pictures: _pictures,
      specifications: [
        for (final sp in _specs)
          if (sp.name.isNotEmpty || sp.value.isNotEmpty) sp,
      ],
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
    _set(() {
      _attributes = r.attributes;
      _combinations = r.combinations;
    });
  }

  /// Removes [p] after a confirmation when a value or variant shows it; those
  /// references are cleared, since the server refuses unknown picture ids.
  Future<void> _removePicture(ProductPicture p) async {
    final id = p.pictureId;
    final usedByValues = _attributes
        .expand((a) => a.values)
        .where((v) => v.pictureId == id)
        .length;
    final usedByVariants = _combinations.where((c) => c.pictureId == id).length;
    if (usedByValues + usedByVariants > 0 &&
        !await confirmDialog(
          context,
          title: 'Remove picture',
          message:
              'It is shown for ${[if (usedByValues > 0) '$usedByValues attribute value(s)', if (usedByVariants > 0) '$usedByVariants variant(s)'].join(' and ')}. They will show the main picture instead.',
          confirm: 'Remove',
          destructive: true,
          icon: Icons.delete_outline_rounded,
        )) {
      return;
    }
    if (!mounted) return;
    _set(() {
      _pictures = [
        for (final (i, x) in _pictures.where((x) => x.pictureId != id).indexed)
          x.copyWith(displayOrder: i),
      ];
      _attributes = [
        for (final a in _attributes)
          ProductAttribute(
            attributeId: a.attributeId,
            name: a.name,
            controlType: a.controlType,
            isRequired: a.isRequired,
            displayOrder: a.displayOrder,
            values: [
              for (final v in a.values)
                v.pictureId == id
                    ? AttributeValue(
                        valueId: v.valueId,
                        name: v.name,
                        colorRgb: v.colorRgb,
                        priceAdjustment: v.priceAdjustment,
                        isPreSelected: v.isPreSelected,
                        displayOrder: v.displayOrder,
                      )
                    : v,
            ],
          ),
      ];
      _combinations = [
        for (final c in _combinations)
          c.pictureId == id
              ? ProductCombination(
                  selections: c.selections,
                  sku: c.sku,
                  stockQuantity: c.stockQuantity,
                  overriddenPrice: c.overriddenPrice,
                  overriddenOldPrice: c.overriddenOldPrice,
                )
              : c,
      ];
    });
  }

  Future<void> _save() => submit(
    () => ref.read(saveProductUseCaseProvider)(
      SaveProductParams(_build(), id: widget.existing?.productId),
    ),
    successMessage: _editing ? 'Product saved' : 'Product created',
    onSuccess: (_) {
      ref.invalidate(productsControllerProvider);
      if (_editing) {
        ref.invalidate(productDetailProvider(widget.existing!.productId));
      }
    },
  );

  /// Runs a one-off change on the stored product, then reloads it.
  Future<void> _quick(
    Future<Result<void>> Function() change,
    String done, {
    VoidCallback? onDone,
  }) async {
    final r = await runBusy(change);
    if (!mounted || r == null) return;
    switch (r) {
      case Ok():
        if (onDone != null) setState(onDone);
        ref.invalidate(productsControllerProvider);
        ref.invalidate(productDetailProvider(widget.existing!.productId));
        AppToast.success(context, done);
      case Err(:final failure):
        AppToast.error(
          context,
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
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    final r = await runBusy(
      () => ref.read(deleteProductUseCaseProvider)(p.productId),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case Ok():
        ref.invalidate(productsControllerProvider);
        AppToast.success(context, 'Product deleted');
        context.go('/products');
      case Err(:final failure):
        AppToast.error(context, failure.message);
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

  String? _intMin(String? v, int min) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null) return 'Whole number';
    return n < min ? 'At least $min' : null;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.existing;
    final cats = ref.watch(categoriesListProvider).valueOrNull;
    final brands = ref.watch(manufacturersListProvider).valueOrNull;
    final catNames = <int, String>{
      for (final c in cats ?? []) c.categoryId: c.name,
    };
    final brandNames = <int, String>{
      for (final b in brands ?? []) b.manufacturerId: b.name,
    };
    final text = Theme.of(context).textTheme;

    void togglePublished() {
      final cur = widget.existing!;
      _quick(
        () => ref.read(setProductPublishedUseCaseProvider)(
          SetProductPublishedParams(cur.productId, !cur.published),
        ),
        cur.published ? 'Product hidden' : 'Product published',
      );
    }

    void updateStock() {
      final n = int.tryParse(_stock.text.trim());
      if (n == null || n < 0) {
        AppToast.error(context, 'Stock must be 0 or more');
        return;
      }
      _quick(
        () => ref.read(setProductStockUseCaseProvider)(
          SetProductStockParams(widget.existing!.productId, n),
        ),
        'Stock updated',
        onDone: () => _storedStock = '$n',
      );
    }

    return AppFormScaffold(
      section: 'Products',
      title: _editing ? 'Edit product' : 'New product',
      subtitle: _editing ? 'Product #${p!.productId}' : null,
      formKey: formKey,
      saving: saving,
      uploading: uploading,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      onSave: _save,
      onLeave: leave,
      sections: [
        FormNavEntry(
          'Basics',
          key: _navKeys[0],
          hasError: ['name', 'sku', 'seName'].any((f) => fieldError(f) != null),
        ),
        FormNavEntry(
          'Pricing and stock',
          key: _navKeys[1],
          hasError: [
            'price',
            'oldPrice',
            'orderMinimumQuantity',
            'orderMaximumQuantity',
          ].any((f) => fieldError(f) != null),
        ),
        FormNavEntry('Organisation', key: _navKeys[2]),
        FormNavEntry('Pictures', key: _navKeys[3], count: _pictures.length),
        FormNavEntry(
          'Specifications',
          key: _navKeys[4],
          count: _specs.where((x) => x.name.isNotEmpty).length,
        ),
        FormNavEntry('Options', key: _navKeys[5]),
        FormNavEntry(
          'Variants',
          key: _navKeys[6],
          count: _combinations.isEmpty ? null : _combinations.length,
        ),
      ],
      menu: [
        if (_editing) ...[
          FormMenuAction(
            p!.published ? 'Hide from store' : 'Publish',
            togglePublished,
            icon: p.published
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          FormMenuAction(
            'Delete',
            _delete,
            icon: Icons.delete_outline_rounded,
            destructive: true,
          ),
        ],
      ],
      children: [
        if (_editing)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: Wrap(
              spacing: Gap.sm,
              children: [
                StatusBadge(
                  p!.published ? 'Published' : 'Hidden',
                  tone: p.published ? BadgeTone.success : BadgeTone.neutral,
                ),
              ],
            ),
          ),
        FormSection(
          key: _navKeys[0],
          title: 'Basics',
          children: [
            FormFull(
              AppTextField(
                controller: _name,
                label: 'Name',
                required: true,
                maxLength: 400,
                serverError: fieldError('name'),
                onChanged: (_) => clearFieldError('name'),
              ),
            ),
            AppTextField(
              controller: _sku,
              label: 'SKU',
              serverError: fieldError('sku'),
              onChanged: (_) => clearFieldError('sku'),
            ),
            AppTextField(
              controller: _seName,
              label: 'URL slug',
              serverError: fieldError('seName'),
              onChanged: (_) => clearFieldError('seName'),
              helper: _editing
                  ? 'Must be unused by any product, category or brand'
                  : 'Left blank, made from the name',
            ),
            FormFull(
              AppTextField(
                controller: _short,
                label: 'Short description',
                maxLines: 2,
                serverError: fieldError('shortDescription'),
              ),
            ),
            FormFull(
              AppTextField(
                controller: _full,
                label: 'Full description (HTML)',
                maxLines: 6,
                minLines: 3,
                serverError: fieldError('fullDescription'),
              ),
            ),
          ],
        ),
        FormSection(
          key: _navKeys[1],
          title: 'Pricing and stock',
          children: [
            MoneyField(
              controller: _price,
              label: 'Price',
              required: true,
              serverError: fieldError('price'),
              onChanged: (_) => clearFieldError('price'),
            ),
            MoneyField(
              controller: _oldPrice,
              label: 'Old price',
              helper: 'Shown struck through',
              serverError: fieldError('oldPrice'),
              onChanged: (_) => clearFieldError('oldPrice'),
            ),
            if (_combinations.isNotEmpty)
              FormFull(
                Text(
                  'Stock is kept per variant (${_combinations.length} variants) and is not edited here.',
                  style: text.bodySmall,
                ),
              )
            else if (!_editing)
              IntField(
                controller: _stock,
                label: 'Stock',
                min: 0,
                serverError: fieldError('stockQuantity'),
              )
            else
              Row(
                children: [
                  Expanded(
                    // Its own Form: typing here is not an edit that the
                    // product's Save would send.
                    child: Form(
                      child: AppTextField(
                        controller: _stock,
                        label: 'Stock',
                        numeric: true,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                  const SizedBox(width: Gap.sm),
                  OutlinedButton(
                    onPressed: saving ? null : updateStock,
                    child: const Text('Update stock'),
                  ),
                ],
              ),
            AppTextField(
              controller: _delivery,
              label: 'Delivery time',
              hint: '2-3 days',
              serverError: fieldError('deliveryDate'),
            ),
            AppTextField(
              controller: _minQty,
              label: 'Min per order',
              numeric: true,
              keyboardType: TextInputType.number,
              serverError: fieldError('orderMinimumQuantity'),
              validator: (v) => _intMin(v, 1),
            ),
            AppTextField(
              controller: _maxQty,
              label: 'Max per order',
              numeric: true,
              keyboardType: TextInputType.number,
              serverError: fieldError('orderMaximumQuantity'),
              validator: (v) {
                final e = _intMin(v, 1);
                if (e != null) return e;
                final min = int.tryParse(_minQty.text.trim());
                return min != null && int.parse(v!.trim()) < min
                    ? 'Not below min'
                    : null;
              },
            ),
          ],
        ),
        FormSection(
          key: _navKeys[2],
          title: 'Organisation',
          children: [
            FormFull(
              _PickerRow(
                label: 'Categories',
                names: [for (final id in _categories) catNames[id] ?? '#$id'],
                loading: cats == null,
                onEdit: () => _pick(
                  title: 'Categories',
                  options: catNames,
                  selected: _categories,
                  onDone: (v) => _set(() => _categories = v),
                ),
              ),
            ),
            FormFull(
              _PickerRow(
                label: 'Brands',
                names: [for (final id in _brands) brandNames[id] ?? '#$id'],
                loading: brands == null,
                onEdit: () => _pick(
                  title: 'Brands',
                  options: brandNames,
                  selected: _brands,
                  onDone: (v) => _set(() => _brands = v),
                ),
              ),
            ),
            AppTextField(
              controller: _tags,
              label: 'Tags',
              helper: 'Separated by commas',
              serverError: fieldError('tags'),
            ),
            IntField(
              controller: _order,
              label: 'Display order',
              min: 0,
              serverError: fieldError('displayOrder'),
            ),
          ],
        ),
        FormSection(
          key: _navKeys[3],
          title: 'Pictures',
          description:
              'The first picture is the main one, shown in lists and the cart.',
          columns: 1,
          children: [
            ProductPicturesEditor(
              pictures: _pictures,
              enabled: !saving,
              onBusyChanged: setUploading,
              onChanged: (v) => _set(() => _pictures = v),
              onRemove: _removePicture,
            ),
          ],
        ),
        FormSection(
          key: _navKeys[4],
          title: 'Specifications',
          description: 'Shown as a table on the product page, in this order.',
          columns: 1,
          children: [
            ProductSpecsEditor(
              initial: _specs,
              enabled: !saving,
              onChanged: (v) => _set(() => _specs = v),
            ),
          ],
        ),
        FormSection(
          key: _navKeys[5],
          title: 'Options',
          children: [
            if (!_editing)
              SwitchField(
                label: 'Published',
                value: _published,
                onChanged: (v) => _set(() => _published = v),
              ),
            SwitchField(
              label: 'Show on homepage',
              value: _home,
              onChanged: (v) => _set(() => _home = v),
            ),
            SwitchField(
              label: 'Mark as new',
              value: _isNew,
              onChanged: (v) => _set(() => _isNew = v),
            ),
            SwitchField(
              label: 'Free shipping',
              value: _freeShipping,
              onChanged: (v) => _set(() => _freeShipping = v),
            ),
            SwitchField(
              label: 'Disable buy button',
              value: _disableBuy,
              onChanged: (v) => _set(() => _disableBuy = v),
            ),
          ],
        ),
        FormSection(
          key: _navKeys[6],
          title: 'Variants',
          columns: 1,
          children: [
            Text(
              _attributes.isEmpty
                  ? 'No attributes or variants. Add them for choices like size or colour.'
                  : '${_attributes.length} attribute(s) · ${_combinations.length} variant(s)',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: saving ? null : _editVariants,
                icon: const Icon(Icons.tune),
                label: const Text('Edit variants'),
              ),
            ),
            Text('Changes are saved with the product.', style: text.bodySmall),
          ],
        ),
      ],
    );
  }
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
