import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_groups/domain/entities/catalog_group.dart';
import '../../../catalog_groups/presentation/providers/catalog_groups_providers.dart';
import '../../domain/entities/catalog_product.dart';
import '../providers/catalog_products_providers.dart';
import '../../../languages/domain/entities/language.dart';
import '../../../languages/presentation/widgets/translate_action.dart';
import 'catalog_products_screen.dart';

class CatalogProductFormScreen extends ConsumerWidget {
  const CatalogProductFormScreen({super.key, this.id});
  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const _ProductForm();
    return ref
        .watch(catalogProductProvider(id))
        .when(
          skipLoadingOnReload: true,
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit product')),
            body: const FormSkeleton(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit product')),
            body: ErrorState(
              error: e,
              onRetry: () => ref.invalidate(catalogProductProvider(id)),
            ),
          ),
          data: (p) => _ProductForm(key: ValueKey(p.id), existing: p),
        );
  }
}

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm({super.key, this.existing});
  final CatalogProduct? existing;

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm>
    with FormSubmitMixin<_ProductForm> {
  late final CatalogProduct _src =
      widget.existing ?? const CatalogProduct(name: '');
  late final _name = TextEditingController(text: _src.name);
  late final _slug = TextEditingController(text: _src.slug);
  late final _short = TextEditingController(text: _src.shortDescription);
  late final _description = TextEditingController(text: _src.description);
  late final _tags = TextEditingController(text: _src.tags.join(', '));
  late final _delivery = TextEditingController(text: _src.deliveryEstimate);
  late final _order = TextEditingController(text: '${_src.displayOrder}');
  late final _metaTitle = TextEditingController(text: _src.metaTitle);
  late final _metaDescription = TextEditingController(
    text: _src.metaDescription,
  );
  late final _metaKeywords = TextEditingController(text: _src.metaKeywords);
  final _sku = TextEditingController();
  final _barcode = TextEditingController();
  final _price = TextEditingController();
  final _salePrice = TextEditingController();
  late ProductType _type = _src.type;
  late int? _brand = _src.brandId;
  late List<int> _categories = [..._src.categoryIds];
  late bool _freeShipping = _src.isFreeShipping;
  late bool _home = _src.showOnHomepage;
  late bool _markNew = _src.markAsNew;

  /// Why the last publish or archive was refused.
  Failure? _statusFailure;

  bool get _editing => widget.existing != null;

  @override
  String get fallbackLocation => '/products';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'slug',
    'description',
    'shortDescription',
    'brandId',
    'categoryIds',
  ];

  List<TextEditingController> get _controllers => [
    _name,
    _slug,
    _short,
    _description,
    _tags,
    _delivery,
    _order,
    _metaTitle,
    _metaDescription,
    _metaKeywords,
    _sku,
    _barcode,
    _price,
    _salePrice,
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  CatalogProduct _build() => CatalogProduct(
    id: widget.existing?.id,
    name: _name.text.trim(),
    slug: _text(_slug),
    type: _type,
    brandId: _brand,
    categoryIds: _categories,
    description: _text(_description),
    shortDescription: _text(_short),
    isFreeShipping: _freeShipping,
    deliveryEstimate: _text(_delivery),
    showOnHomepage: _home,
    markAsNew: _markNew,
    displayOrder: int.tryParse(_order.text.trim()) ?? 0,
    tags: [
      for (final t in _tags.text.split(','))
        if (t.trim().isNotEmpty) t.trim(),
    ],
    metaTitle: _text(_metaTitle),
    metaDescription: _text(_metaDescription),
    metaKeywords: _text(_metaKeywords),
  );

  void _set(VoidCallback change) {
    setState(change);
    markDirty();
  }

  void _refresh() {
    ref.invalidate(catalogProductsListProvider);
    if (_editing) {
      ref.invalidate(catalogProductProvider(widget.existing!.id!));
    }
  }

  Future<void> _save() async {
    final repo = ref.read(catalogProductsRepositoryProvider);
    final router = GoRouter.of(context);
    final saved = await submit(
      () => _editing
          ? repo.update(_build())
          : repo.create(
              _build(),
              variant: _type == ProductType.simple
                  ? FirstVariant(
                      sku: _sku.text.trim(),
                      barcode: _text(_barcode),
                      regularPrice: _text(_price),
                      salePrice: _text(_salePrice),
                    )
                  : null,
            ),
      successMessage: _editing ? 'Product saved' : 'Draft created',
      onSuccess: (_) => _refresh(),
      leaveOnSuccess: _editing,
    );
    // A new product goes on to its own screen, for the pictures and so on.
    if (!_editing && saved != null) {
      router.pushReplacement('/products/${saved.id}');
    }
  }

  Future<void> _setStatus(ProductStatus status) async {
    if (dirty) {
      AppToast.info(context, 'Save your changes first');
      return;
    }
    final r = await runBusy(
      () => ref
          .read(catalogProductsRepositoryProvider)
          .setStatus(widget.existing!.id!, status),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case Ok():
        setState(() => _statusFailure = null);
        AppToast.success(context, 'Product is now ${status.label}');
        _refresh();
      case Err(:final failure):
        setState(() => _statusFailure = failure);
        AppToast.error(context, failure.message);
    }
  }

  Future<void> _delete() async {
    final p = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete product',
      message:
          '"${p.name}" and its variants will be deleted. Their SKUs and slugs cannot be used again.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    if (!mounted) return;
    final ok = await runAction(
      context,
      ref.read(catalogProductsRepositoryProvider).delete(p.id!),
      success: 'Product deleted',
    );
    if (!ok || !mounted) return;
    ref.invalidate(catalogProductsListProvider);
    context.go('/products');
  }

  Future<void> _addCategory(List<CatalogGroup> all) async {
    final picked = await showEntityPicker(
      context,
      title: 'Add category',
      search: (q) async => [
        for (final c in all)
          if (!_categories.contains(c.id) &&
              c.name.toLowerCase().contains(q.toLowerCase()))
            EntityOption(c.id!, c.name),
      ],
    );
    if (picked != null && mounted) {
      _set(() => _categories = [..._categories, picked.id]);
      clearFieldError('categoryIds');
    }
  }

  Widget _link(String label, IconData icon, String path) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(label),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () async {
      await context.push('/products/${widget.existing!.id}/$path');
      if (mounted) _refresh();
    },
  );

  @override
  Widget build(BuildContext context) {
    final brands = ref
        .watch(allCatalogGroupsProvider(GroupKind.brand))
        .valueOrNull;
    final categories = ref
        .watch(allCatalogGroupsProvider(GroupKind.category))
        .valueOrNull;
    final names = {
      for (final c in categories ?? const <CatalogGroup>[]) c.id: c.name,
    };
    final status = widget.existing?.status;

    return AppFormScaffold(
      section: 'Products',
      title: _editing ? 'Edit product' : 'New product',
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure ?? _statusFailure,
      onChanged: markDirty,
      onSave: _save,
      onLeave: leave,
      menu: [
        if (_editing) ...[
          FormMenuAction(
            'Translate',
            () => openTranslation(
              context,
              ref,
              TranslatableEntity.product,
              widget.existing!.id!,
            ),
            icon: Icons.translate,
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
        if (status != null)
          FormSection(
            columns: 1,
            children: [
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  productStatusBadge(status),
                  if (status != ProductStatus.active)
                    FilledButton.tonal(
                      onPressed: () => _setStatus(ProductStatus.active),
                      child: const Text('Publish'),
                    ),
                  if (status != ProductStatus.draft)
                    OutlinedButton(
                      onPressed: () => _setStatus(ProductStatus.draft),
                      child: const Text('Back to draft'),
                    ),
                  if (status != ProductStatus.archived)
                    OutlinedButton(
                      onPressed: () => _setStatus(ProductStatus.archived),
                      child: const Text('Archive'),
                    ),
                ],
              ),
              _link('Specifications', Icons.list_alt_rounded, 'specifications'),
              _link('Pictures', Icons.photo_library_outlined, 'images'),
              _link('Variants', Icons.style_outlined, 'variants'),
              _link('Prices', Icons.sell_outlined, 'prices'),
            ],
          ),
        FormSection(
          title: 'Details',
          children: [
            AppTextField(
              controller: _name,
              label: 'Name',
              required: true,
              serverError: fieldError('name'),
              onChanged: (_) => clearFieldError('name'),
            ),
            AppSelectField<ProductType>(
              label: 'Type',
              value: _type,
              helper: _editing ? 'Changes only without variants' : null,
              options: [
                for (final t in ProductType.values) SelectOption(t, t.label),
              ],
              onChanged: (v) => _set(() => _type = v),
            ),
            AppSelectField<int?>(
              key: ValueKey('brand-${brands?.length}'),
              label: 'Brand',
              value: (brands?.any((b) => b.id == _brand) ?? false)
                  ? _brand
                  : null,
              hint: brands == null ? 'Loading…' : 'None',
              options: [
                const SelectOption(null, 'None'),
                for (final b in brands ?? const <CatalogGroup>[])
                  SelectOption(b.id, b.name),
              ],
              onChanged: brands == null ? null : (v) => _set(() => _brand = v),
            ),
            AppTextField(
              controller: _slug,
              label: 'URL slug',
              helper: _editing ? null : 'Left blank, made from the name',
              autocorrect: false,
              serverError: fieldError('slug'),
              onChanged: (_) => clearFieldError('slug'),
            ),
            FormFull(
              FieldShell(
                label: 'Categories',
                child: InputDecorator(
                  decoration: InputDecoration(
                    helperText:
                        'The first is the primary one; tap to make primary',
                    error: fieldError('categoryIds') == null
                        ? null
                        : FieldMessage(fieldError('categoryIds')!, error: true),
                  ),
                  child: Wrap(
                    spacing: Gap.sm,
                    runSpacing: Gap.xs,
                    children: [
                      for (final id in _categories)
                        InputChip(
                          label: Text(names[id] ?? '#$id'),
                          selected: id == _categories.first,
                          onPressed: () => _set(
                            () => _categories = [
                              id,
                              ..._categories.where((c) => c != id),
                            ],
                          ),
                          onDeleted: () => _set(
                            () => _categories = [
                              ..._categories.where((c) => c != id),
                            ],
                          ),
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.add),
                        label: const Text('Add'),
                        onPressed: categories == null
                            ? null
                            : () => _addCategory(categories),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (!_editing && _type == ProductType.simple)
          FormSection(
            title: 'SKU and price',
            description: 'A price is needed before publishing.',
            children: [
              AppTextField(
                controller: _sku,
                label: 'SKU',
                required: true,
                autocorrect: false,
              ),
              AppTextField(controller: _barcode, label: 'Barcode'),
              MoneyField(
                controller: _price,
                label: 'Regular price',
                maxDecimals: 2,
              ),
              MoneyField(
                controller: _salePrice,
                label: 'Sale price',
                maxDecimals: 2,
              ),
            ],
          ),
        FormSection(
          title: 'Description',
          columns: 1,
          children: [
            AppTextField(
              controller: _short,
              label: 'Short description',
              maxLines: 3,
              minLines: 2,
              serverError: fieldError('shortDescription'),
            ),
            AppTextField(
              controller: _description,
              label: 'Description (HTML)',
              maxLines: 8,
              minLines: 4,
              serverError: fieldError('description'),
            ),
            AppTextField(controller: _tags, label: 'Tags, separated by commas'),
          ],
        ),
        FormSection(
          title: 'Display and delivery',
          children: [
            AppTextField(controller: _delivery, label: 'Delivery estimate'),
            IntField(controller: _order, label: 'Display order'),
            SwitchField(
              label: 'Free shipping',
              value: _freeShipping,
              onChanged: (v) => _set(() => _freeShipping = v),
            ),
            SwitchField(
              label: 'Show on homepage',
              value: _home,
              onChanged: (v) => _set(() => _home = v),
            ),
            SwitchField(
              label: 'Mark as new',
              value: _markNew,
              onChanged: (v) => _set(() => _markNew = v),
            ),
          ],
        ),
        FormSection(
          title: 'Search engines',
          columns: 1,
          children: [
            AppTextField(controller: _metaTitle, label: 'Meta title'),
            AppTextField(
              controller: _metaDescription,
              label: 'Meta description',
              maxLines: 3,
              minLines: 2,
            ),
            AppTextField(controller: _metaKeywords, label: 'Meta keywords'),
          ],
        ),
      ],
    );
  }
}
