import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_attributes/domain/entities/attribute.dart';
import '../../domain/entities/catalog_product.dart';
import '../providers/catalog_products_providers.dart';

class SpecificationsScreen extends ConsumerWidget {
  const SpecificationsScreen({super.key, required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attributes = ref.watch(productAttributesProvider(productId));
    final values = ref.watch(specificationsProvider(productId));
    final error = attributes.error ?? values.error;
    if (error != null || !attributes.hasValue || !values.hasValue) {
      return Scaffold(
        appBar: AppBar(title: const Text('Specifications')),
        body: error == null
            ? const FormSkeleton()
            : ErrorState(
                error: error,
                onRetry: () {
                  ref.invalidate(catalogProductProvider(productId));
                  ref.invalidate(specificationsProvider(productId));
                },
              ),
      );
    }
    final specs = [
      for (final a in attributes.requireValue)
        if (a.attribute.scope == AttributeScope.specification) a,
    ];
    if (specs.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Specifications')),
        body: const EmptyState(
          message:
              'The product\'s categories have no specification attributes yet.',
        ),
      );
    }
    return _SpecsForm(
      productId: productId,
      attributes: specs,
      values: {for (final v in values.requireValue) v.attributeId: v},
    );
  }
}

class _SpecsForm extends ConsumerStatefulWidget {
  const _SpecsForm({
    required this.productId,
    required this.attributes,
    required this.values,
  });
  final int productId;
  final List<CategoryAttribute> attributes;
  final Map<int, Specification> values;

  @override
  ConsumerState<_SpecsForm> createState() => _SpecsFormState();
}

class _SpecsFormState extends ConsumerState<_SpecsForm>
    with FormSubmitMixin<_SpecsForm> {
  late final Map<int, TextEditingController> _text = {
    for (final a in widget.attributes)
      if (a.attribute.inputType == AttributeInputType.text ||
          a.attribute.inputType == AttributeInputType.number)
        a.attribute.id!: TextEditingController(
          text:
              widget.values[a.attribute.id]?.textValue ??
              widget.values[a.attribute.id]?.numberValue?.toString(),
        ),
  };
  late final Map<int, bool?> _bools = {
    for (final a in widget.attributes)
      a.attribute.id!: widget.values[a.attribute.id]?.booleanValue,
  };
  late final Map<int, Set<int>> _options = {
    for (final a in widget.attributes)
      a.attribute.id!: {...?widget.values[a.attribute.id]?.optionIds},
  };

  @override
  String get fallbackLocation => '/products/${widget.productId}';

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// The values filled in; blank attributes are not sent.
  List<Specification> _build() {
    final out = <Specification>[];
    for (final a in widget.attributes) {
      final id = a.attribute.id!;
      final text = _text[id]?.text.trim() ?? '';
      switch (a.attribute.inputType) {
        case AttributeInputType.text:
          if (text.isNotEmpty) {
            out.add(Specification(attributeId: id, textValue: text));
          }
        case AttributeInputType.number:
          final n = num.tryParse(text);
          if (n != null) {
            out.add(Specification(attributeId: id, numberValue: n));
          }
        case AttributeInputType.boolean:
          if (_bools[id] != null) {
            out.add(Specification(attributeId: id, booleanValue: _bools[id]));
          }
        case AttributeInputType.select || AttributeInputType.multiSelect:
          if (_options[id]!.isNotEmpty) {
            out.add(
              Specification(attributeId: id, optionIds: [..._options[id]!]),
            );
          }
      }
    }
    return out;
  }

  Future<void> _save() => submit(
    () => ref
        .read(catalogProductsRepositoryProvider)
        .saveSpecifications(widget.productId, _build()),
    successMessage: 'Specifications saved',
    onSuccess: (_) => ref.invalidate(specificationsProvider(widget.productId)),
  );

  Widget _field(CategoryAttribute c) {
    final a = c.attribute;
    final id = a.id!;
    final name = a.unit == null ? a.name : '${a.name} (${a.unit})';
    final label = c.isRequired ? '$name *' : name;
    switch (a.inputType) {
      case AttributeInputType.text:
        return AppTextField(controller: _text[id]!, label: label);
      case AttributeInputType.number:
        return AppTextField(
          controller: _text[id]!,
          label: label,
          numeric: true,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          validator: (v) =>
              v == null || v.trim().isEmpty || num.tryParse(v.trim()) != null
              ? null
              : 'Enter a number',
        );
      case AttributeInputType.boolean:
        return DropdownButtonFormField<bool?>(
          initialValue: _bools[id],
          decoration: InputDecoration(labelText: label),
          items: const [
            DropdownMenuItem(value: null, child: Text('Not set')),
            DropdownMenuItem(value: true, child: Text('Yes')),
            DropdownMenuItem(value: false, child: Text('No')),
          ],
          onChanged: (v) {
            setState(() => _bools[id] = v);
            markDirty();
          },
        );
      case AttributeInputType.select || AttributeInputType.multiSelect:
        final many = a.inputType == AttributeInputType.multiSelect;
        return InputDecorator(
          decoration: InputDecoration(labelText: label),
          child: Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.xs,
            children: [
              for (final o in a.options)
                FilterChip(
                  label: Text(o.value),
                  selected: _options[id]!.contains(o.id),
                  onSelected: (on) {
                    setState(() {
                      if (!many) _options[id]!.clear();
                      on
                          ? _options[id]!.add(o.id!)
                          : _options[id]!.remove(o.id);
                    });
                    markDirty();
                  },
                ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    section: 'Products',
    title: 'Specifications',
    formKey: formKey,
    saving: saving,
    dirty: dirty,
    failure: failure,
    onChanged: markDirty,
    onSave: _save,
    onLeave: leave,
    children: [
      FormSection(
        description: '* is needed before publishing.',
        columns: 1,
        children: [for (final a in widget.attributes) _field(a)],
      ),
    ],
  );
}
