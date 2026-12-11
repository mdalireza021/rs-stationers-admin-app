import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_attributes/domain/entities/attribute.dart';
import '../../../catalog_products/domain/entities/catalog_product.dart';
import '../../../catalog_products/presentation/providers/catalog_products_providers.dart';
import '../../domain/entities/variant.dart';
import '../providers/variants_providers.dart';

class VariantFormScreen extends ConsumerWidget {
  const VariantFormScreen({super.key, required this.productId, this.variantId});
  final int productId;
  final int? variantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = variantId;
    final axes = ref.watch(variantAxesProvider(productId));
    final attributes = ref.watch(productAttributesProvider(productId));
    final product = ref.watch(catalogProductProvider(productId));
    final variant = id == null
        ? null
        : ref.watch(variantProvider((productId: productId, variantId: id)));
    final error =
        axes.error ?? attributes.error ?? product.error ?? variant?.error;
    if (error != null ||
        !axes.hasValue ||
        !attributes.hasValue ||
        !product.hasValue ||
        (variant != null && !variant.hasValue)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Variant')),
        body: error == null
            ? const FormSkeleton()
            : ErrorState(
                error: error,
                onRetry: () {
                  ref.invalidate(variantAxesProvider(productId));
                  ref.invalidate(catalogProductProvider(productId));
                  if (id != null) {
                    ref.invalidate(
                      variantProvider((productId: productId, variantId: id)),
                    );
                  }
                },
              ),
      );
    }
    final options = {
      for (final a in attributes.requireValue)
        a.attribute.id: a.attribute.options,
    };
    return _VariantForm(
      productId: productId,
      existing: variant?.requireValue,
      axes: axes.requireValue,
      options: {
        for (final a in axes.requireValue)
          a.attributeId: options[a.attributeId] ?? const <AttributeOption>[],
      },
      published: product.requireValue.status == ProductStatus.active,
    );
  }
}

class _VariantForm extends ConsumerStatefulWidget {
  const _VariantForm({
    required this.productId,
    this.existing,
    required this.axes,
    required this.options,
    required this.published,
  });
  final int productId;
  final Variant? existing;
  final List<VariantAxis> axes;
  final Map<int, List<AttributeOption>> options;
  final bool published;

  @override
  ConsumerState<_VariantForm> createState() => _VariantFormState();
}

class _VariantFormState extends ConsumerState<_VariantForm>
    with FormSubmitMixin<_VariantForm> {
  late final Variant? _src = widget.existing;
  late final _sku = TextEditingController(text: _src?.sku);
  late final _barcode = TextEditingController(text: _src?.barcode);
  late final _weight = _number(_src?.weightGrams);
  late final _length = _number(_src?.lengthMm);
  late final _width = _number(_src?.widthMm);
  late final _height = _number(_src?.heightMm);
  late final _min = _number(_src?.orderMinimum);
  late final _max = _number(_src?.orderMaximum);
  late final _position = _number(_src?.position);

  // A new variant of a published product starts inactive: it needs a price.
  late bool _active = _src?.active ?? !widget.published;
  late bool _default = _src?.isDefault ?? false;
  late final Map<int, int?> _chosen = {
    for (final a in widget.axes)
      a.attributeId: _src?.values
          .where((v) => v.attributeId == a.attributeId)
          .firstOrNull
          ?.optionId,
  };

  TextEditingController _number(int? v) =>
      TextEditingController(text: v?.toString());

  @override
  String get fallbackLocation => '/products/${widget.productId}/variants';

  @override
  Iterable<String> get serverFieldKeys => const ['sku', 'barcode'];

  @override
  void dispose() {
    for (final c in [
      _sku,
      _barcode,
      _weight,
      _length,
      _width,
      _height,
      _min,
      _max,
      _position,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _int(TextEditingController c) => int.tryParse(c.text.trim());

  Variant _build() => Variant(
    id: _src?.id,
    sku: _sku.text.trim(),
    barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
    active: _active,
    isDefault: _default,
    position: _int(_position),
    weightGrams: _int(_weight),
    lengthMm: _int(_length),
    widthMm: _int(_width),
    heightMm: _int(_height),
    orderMinimum: _int(_min),
    orderMaximum: _int(_max),
    optionIds: [for (final a in widget.axes) ?_chosen[a.attributeId]],
  );

  void _invalidate() {
    ref.invalidate(variantsProvider(widget.productId));
    if (_src != null) {
      ref.invalidate(
        variantProvider((productId: widget.productId, variantId: _src.id!)),
      );
    }
  }

  Future<void> _save() => submit(
    () => ref.read(variantsRepositoryProvider).save(widget.productId, _build()),
    successMessage: 'Variant saved',
    onSuccess: (_) => _invalidate(),
  );

  Future<void> _delete() async {
    if (!await confirmDialog(
      context,
      title: 'Delete variant',
      message: 'Its SKU can never be used again.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    if (!mounted) return;
    final ok = await runAction(
      context,
      ref.read(variantsRepositoryProvider).delete(widget.productId, _src!.id!),
      success: 'Variant deleted',
    );
    if (!ok || !mounted) return;
    ref.invalidate(variantsProvider(widget.productId));
    leave(force: true);
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    section: 'Variants',
    title: _src == null ? 'New variant' : _src.title,
    formKey: formKey,
    saving: saving,
    dirty: dirty,
    failure: failure,
    onChanged: markDirty,
    onSave: _save,
    onLeave: leave,
    menu: [
      if (_src != null)
        FormMenuAction(
          'Delete',
          _delete,
          icon: Icons.delete_outline_rounded,
          destructive: true,
        ),
    ],
    children: [
      FormSection(
        title: 'Variant',
        children: [
          AppTextField(
            controller: _sku,
            label: 'SKU',
            required: true,
            autocorrect: false,
            serverError: fieldError('sku'),
            onChanged: (_) => clearFieldError('sku'),
          ),
          AppTextField(
            controller: _barcode,
            label: 'Barcode',
            serverError: fieldError('barcode'),
            onChanged: (_) => clearFieldError('barcode'),
          ),
          for (final a in widget.axes)
            DropdownButtonFormField<int>(
              initialValue: _chosen[a.attributeId],
              isExpanded: true,
              decoration: InputDecoration(labelText: '${a.name} *'),
              validator: (v) => v == null ? 'Required' : null,
              items: [
                for (final o in widget.options[a.attributeId]!)
                  DropdownMenuItem(value: o.id, child: Text(o.value)),
              ],
              onChanged: (v) => _chosen[a.attributeId] = v,
            ),
          SwitchField(
            label: 'Active',
            description: widget.published && _src == null
                ? 'Set its price before turning this on'
                : null,
            value: _active,
            onChanged: (v) {
              setState(() => _active = v);
              markDirty();
            },
          ),
          SwitchField(
            label: 'Default variant',
            // The default moves by choosing another one, never by turning off.
            value: _default,
            onChanged: _src?.isDefault == true
                ? null
                : (v) {
                    setState(() => _default = v);
                    markDirty();
                  },
          ),
        ],
      ),
      FormSection(
        title: 'Size and order limits',
        children: [
          IntField(controller: _weight, label: 'Weight (g)', min: 0),
          IntField(controller: _length, label: 'Length (mm)', min: 0),
          IntField(controller: _width, label: 'Width (mm)', min: 0),
          IntField(controller: _height, label: 'Height (mm)', min: 0),
          IntField(
            controller: _min,
            label: 'Smallest order',
            helper: 'Blank means 1',
            min: 1,
          ),
          IntField(
            controller: _max,
            label: 'Largest order',
            helper: 'Blank means 10000',
            min: 1,
          ),
          IntField(controller: _position, label: 'Position', min: 0),
        ],
      ),
      if (_src != null)
        OutlinedButton.icon(
          onPressed: () => context.push(
            '/products/${widget.productId}/variants/${_src.id}/images',
          ),
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Pictures of this variant'),
        ),
    ],
  );
}
