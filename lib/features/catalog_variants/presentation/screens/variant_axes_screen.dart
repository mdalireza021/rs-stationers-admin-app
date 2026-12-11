import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_attributes/domain/entities/attribute.dart';
import '../../../catalog_products/presentation/providers/catalog_products_providers.dart';
import '../../domain/entities/variant.dart';
import '../providers/variants_providers.dart';

/// What the variants of a product differ by, in order.
class VariantAxesScreen extends ConsumerWidget {
  const VariantAxesScreen({super.key, required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final axes = ref.watch(variantAxesProvider(productId));
    final attributes = ref.watch(productAttributesProvider(productId));
    final variants = ref.watch(variantsProvider(productId));
    final error = axes.error ?? attributes.error ?? variants.error;
    if (error != null ||
        !axes.hasValue ||
        !attributes.hasValue ||
        !variants.hasValue) {
      return Scaffold(
        appBar: AppBar(title: const Text('Variant axes')),
        body: error == null
            ? const FormSkeleton()
            : ErrorState(
                error: error,
                onRetry: () {
                  ref.invalidate(variantAxesProvider(productId));
                  ref.invalidate(catalogProductProvider(productId));
                  ref.invalidate(variantsProvider(productId));
                },
              ),
      );
    }
    return _AxesForm(
      productId: productId,
      saved: axes.requireValue,
      available: [
        for (final a in attributes.requireValue)
          if (a.attribute.scope == AttributeScope.variantOption) a.attribute,
      ],
      hasVariants: variants.requireValue.isNotEmpty,
    );
  }
}

class _AxesForm extends ConsumerStatefulWidget {
  const _AxesForm({
    required this.productId,
    required this.saved,
    required this.available,
    required this.hasVariants,
  });
  final int productId;
  final List<VariantAxis> saved;
  final List<Attribute> available;
  final bool hasVariants;

  @override
  ConsumerState<_AxesForm> createState() => _AxesFormState();
}

class _AxesFormState extends ConsumerState<_AxesForm>
    with FormSubmitMixin<_AxesForm> {
  late List<VariantAxis> _axes = [...widget.saved];

  @override
  String get fallbackLocation => '/products/${widget.productId}/variants';

  bool _isSaved(VariantAxis a) =>
      widget.saved.any((s) => s.attributeId == a.attributeId);

  void _set(List<VariantAxis> axes) {
    setState(() => _axes = axes);
    markDirty();
  }

  Future<void> _add(Attribute a) async {
    int? option;
    // The variants there are need a value on the new axis.
    if (widget.hasVariants) {
      option = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('${a.name} of the current variants'),
          children: [
            for (final o in a.options)
              SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(o.id),
                child: Text(o.value),
              ),
          ],
        ),
      );
      if (option == null) return;
    }
    if (!mounted) return;
    _set([
      ..._axes,
      VariantAxis(
        attributeId: a.id!,
        name: a.name,
        existingVariantsOptionId: option,
      ),
    ]);
  }

  Future<void> _save() => submit(
    () =>
        ref.read(variantsRepositoryProvider).saveAxes(widget.productId, _axes),
    successMessage: 'Axes saved',
    onSuccess: (_) {
      ref.invalidate(variantAxesProvider(widget.productId));
      ref.invalidate(variantsProvider(widget.productId));
    },
  );

  @override
  Widget build(BuildContext context) {
    final rest = [
      for (final a in widget.available)
        if (!_axes.any((x) => x.attributeId == a.id)) a,
    ];
    return AppFormScaffold(
      section: 'Variants',
      title: 'Variant axes',
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure,
      onSave: _save,
      onLeave: leave,
      children: [
        FormSection(
          description:
              'At most 5. While there are variants, an axis cannot be removed.',
          columns: 1,
          children: [
            for (final (i, a) in _axes.indexed)
              ListCard(
                title: a.name,
                leading: Text('${i + 1}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Move ${a.name} up',
                      icon: const Icon(Icons.arrow_upward_rounded),
                      onPressed: i == 0
                          ? null
                          : () => _set(
                              [..._axes]
                                ..removeAt(i)
                                ..insert(i - 1, a),
                            ),
                    ),
                    IconButton(
                      tooltip: 'Remove ${a.name}',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: widget.hasVariants && _isSaved(a)
                          ? null
                          : () => _set([..._axes]..removeAt(i)),
                    ),
                  ],
                ),
              ),
            if (_axes.length < 5)
              Wrap(
                spacing: 8,
                children: [
                  for (final a in rest)
                    ActionChip(
                      avatar: const Icon(Icons.add),
                      label: Text(a.name),
                      onPressed: () => _add(a),
                    ),
                ],
              ),
            if (widget.available.isEmpty)
              const Text(
                'Assign a variant option attribute to the product\'s categories first.',
              ),
          ],
        ),
      ],
    );
  }
}
