import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/attribute.dart';
import '../providers/attributes_providers.dart';

class AttributeFormScreen extends ConsumerWidget {
  const AttributeFormScreen({super.key, this.id});
  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const _AttributeForm();
    return ref
        .watch(attributeProvider(id))
        .when(
          skipLoadingOnReload: true,
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit attribute')),
            body: const FormSkeleton(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit attribute')),
            body: ErrorState(
              error: e,
              onRetry: () => ref.invalidate(attributeProvider(id)),
            ),
          ),
          data: (a) => _AttributeForm(existing: a),
        );
  }
}

class _AttributeForm extends ConsumerStatefulWidget {
  const _AttributeForm({this.existing});
  final Attribute? existing;

  @override
  ConsumerState<_AttributeForm> createState() => _AttributeFormState();
}

class _AttributeFormState extends ConsumerState<_AttributeForm>
    with FormSubmitMixin<_AttributeForm> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _key = TextEditingController(text: widget.existing?.key);
  late final _unit = TextEditingController(text: widget.existing?.unit);
  late AttributeInputType _type =
      widget.existing?.inputType ?? AttributeInputType.text;
  late AttributeScope _scope =
      widget.existing?.scope ?? AttributeScope.specification;

  /// Options of an attribute not created yet; saved ones come from the server.
  final List<AttributeOption> _newOptions = [];

  bool get _editing => widget.existing != null;

  @override
  String get fallbackLocation => '/attributes';

  @override
  Iterable<String> get serverFieldKeys => const ['key', 'name', 'unit'];

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _save() => submit(
    () => ref
        .read(attributesRepositoryProvider)
        .save(
          Attribute(
            id: widget.existing?.id,
            key: _key.text.trim(),
            name: _name.text.trim(),
            inputType: _type,
            scope: _scope,
            unit: _unit.text.trim().isEmpty ? null : _unit.text.trim(),
            options: _newOptions,
          ),
        ),
    successMessage: 'Attribute saved',
    onSuccess: (_) {
      ref.invalidate(attributesListProvider);
      if (_editing) {
        ref.invalidate(attributeProvider(widget.existing!.id!));
      }
    },
  );

  Future<void> _delete() async {
    final a = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete attribute',
      message: '"${a.name}" can be deleted only while nothing uses it.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    if (!mounted) return;
    final ok = await runAction(
      context,
      ref.read(attributesRepositoryProvider).delete(a.id!),
      success: 'Attribute deleted',
    );
    if (!ok || !mounted) return;
    ref.invalidate(attributesListProvider);
    context.go('/attributes');
  }

  Future<void> _editOption(AttributeOption? option, {int? index}) async {
    final edited = await showDialog<AttributeOption>(
      context: context,
      builder: (_) => _OptionDialog(option: option),
    );
    if (edited == null || !mounted) return;
    if (!_editing) {
      setState(
        () => index == null
            ? _newOptions.add(edited)
            : _newOptions[index] = edited,
      );
      markDirty();
      return;
    }
    await _changeOptions(
      ref
          .read(attributesRepositoryProvider)
          .saveOption(widget.existing!.id!, edited),
      'Option saved',
    );
  }

  Future<void> _removeOption(AttributeOption o, int index) async {
    if (!_editing) {
      setState(() => _newOptions.removeAt(index));
      return;
    }
    await _changeOptions(
      ref
          .read(attributesRepositoryProvider)
          .deleteOption(widget.existing!.id!, o.id!),
      'Option deleted',
    );
  }

  Future<void> _changeOptions(
    Future<Result<Attribute>> action,
    String success,
  ) async {
    if (await runAction(context, action, success: success) && mounted) {
      ref.invalidate(attributeProvider(widget.existing!.id!));
      ref.invalidate(attributesListProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _editing ? widget.existing!.options : _newOptions;
    final variant = _scope == AttributeScope.variantOption;
    return AppFormScaffold(
      section: 'Attributes',
      title: _editing ? 'Edit attribute' : 'New attribute',
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      onSave: _save,
      onLeave: leave,
      menu: [
        if (_editing)
          FormMenuAction(
            'Delete',
            _delete,
            icon: Icons.delete_outline_rounded,
            destructive: true,
          ),
      ],
      children: [
        FormSection(
          title: 'Details',
          description: _editing ? 'Key, type and use cannot change.' : null,
          children: [
            AppTextField(
              controller: _name,
              label: 'Name',
              required: true,
              serverError: fieldError('name'),
              onChanged: (_) => clearFieldError('name'),
            ),
            AppTextField(
              controller: _key,
              label: 'Key',
              required: true,
              enabled: !_editing,
              autocorrect: false,
              serverError: fieldError('key'),
              onChanged: (_) => clearFieldError('key'),
            ),
            DropdownButtonFormField<AttributeScope>(
              initialValue: _scope,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Used for'),
              items: [
                for (final s in AttributeScope.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: _editing
                  ? null
                  : (v) => setState(() {
                      _scope = v!;
                      // Variant options are always one choice.
                      if (v == AttributeScope.variantOption) {
                        _type = AttributeInputType.select;
                      }
                    }),
            ),
            DropdownButtonFormField<AttributeInputType>(
              key: ValueKey('type-${_scope.code}'),
              initialValue: _type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Type'),
              items: [
                for (final t in AttributeInputType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: _editing || variant
                  ? null
                  : (v) => setState(() => _type = v!),
            ),
            AppTextField(
              controller: _unit,
              label: 'Unit',
              helper: 'For example GB or mm',
              serverError: fieldError('unit'),
              onChanged: (_) => clearFieldError('unit'),
            ),
          ],
        ),
        if (_type.hasOptions)
          FormSection(
            title: 'Options',
            description: _editing ? 'Changes here are saved at once.' : null,
            columns: 1,
            children: [
              for (final (i, o) in options.indexed)
                ListCard(
                  title: o.value,
                  subtitle: o.swatchHex,
                  leading: o.swatchHex == null ? null : Swatch(o.swatchHex!),
                  onTap: () => _editOption(o, index: i),
                  trailing: IconButton(
                    tooltip: 'Delete ${o.value}',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => _removeOption(o, i),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => _editOption(null),
                icon: const Icon(Icons.add),
                label: const Text('Add option'),
              ),
            ],
          ),
      ],
    );
  }
}

/// A dot of a `#RRGGBB` colour.
class Swatch extends StatelessWidget {
  const Swatch(this.hex, {super.key});
  final String hex;

  @override
  Widget build(BuildContext context) {
    final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: v == null ? null : Color(0xFF000000 | v),
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
    );
  }
}

class _OptionDialog extends StatefulWidget {
  const _OptionDialog({this.option});
  final AttributeOption? option;

  @override
  State<_OptionDialog> createState() => _OptionDialogState();
}

class _OptionDialogState extends State<_OptionDialog> {
  final _form = GlobalKey<FormState>();
  late final _value = TextEditingController(text: widget.option?.value);
  late final _swatch = TextEditingController(text: widget.option?.swatchHex);
  late final _order = TextEditingController(
    text: widget.option?.displayOrder?.toString(),
  );

  @override
  void dispose() {
    _value.dispose();
    _swatch.dispose();
    _order.dispose();
    super.dispose();
  }

  void _done() {
    if (!_form.currentState!.validate()) return;
    final swatch = _swatch.text.trim();
    Navigator.of(context).pop(
      AttributeOption(
        id: widget.option?.id,
        value: _value.text.trim(),
        swatchHex: swatch.isEmpty ? null : swatch,
        displayOrder: int.tryParse(_order.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.option == null ? 'New option' : 'Edit option'),
    content: Form(
      key: _form,
      child: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            AppTextField(controller: _value, label: 'Value', required: true),
            AppTextField(
              controller: _swatch,
              label: 'Colour, #RRGGBB',
              validator: (v) =>
                  v == null ||
                      v.trim().isEmpty ||
                      RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v.trim())
                  ? null
                  : 'Use the form #1E40AF',
            ),
            IntField(controller: _order, label: 'Display order'),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _done, child: const Text('Done')),
    ],
  );
}
