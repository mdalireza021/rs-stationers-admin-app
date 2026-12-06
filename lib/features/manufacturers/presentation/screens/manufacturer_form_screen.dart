import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/manufacturer_detail.dart';
import '../../domain/usecases/manufacturer_use_cases.dart';
import '../providers/manufacturers_providers.dart';

/// Creates a brand ([manufacturerId] null) or edits one.
class ManufacturerFormScreen extends ConsumerWidget {
  const ManufacturerFormScreen({super.key, this.manufacturerId});
  final int? manufacturerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = manufacturerId;
    if (id == null) return const _BrandForm();
    return ref
        .watch(manufacturerDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit brand')),
            body: const SkeletonList(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit brand')),
            body: ErrorState(
              error: e,
              onRetry: () => ref.invalidate(manufacturerDetailProvider(id)),
            ),
          ),
          data: (m) => _BrandForm(existing: m),
        );
  }
}

class _BrandForm extends ConsumerStatefulWidget {
  const _BrandForm({this.existing});
  final ManufacturerDetail? existing;

  @override
  ConsumerState<_BrandForm> createState() => _BrandFormState();
}

class _BrandFormState extends ConsumerState<_BrandForm> {
  final _key = GlobalKey<FormState>();
  late final ManufacturerInput _src =
      widget.existing?.input ?? const ManufacturerInput(name: '');
  late final _name = TextEditingController(text: _src.name);
  late final _seName = TextEditingController(text: _src.seName ?? '');
  late final _description = TextEditingController(text: _src.description ?? '');
  late final _picture = TextEditingController(text: _src.pictureUrl ?? '');
  late final _order = TextEditingController(text: '${_src.displayOrder}');
  late bool _published = _src.published;
  bool _saving = false;
  Failure? _failure;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    for (final c in [_name, _seName, _description, _picture, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  ManufacturerInput _build() => ManufacturerInput(
    name: _name.text.trim(),
    seName: _text(_seName),
    description: _text(_description),
    pictureUrl: _text(_picture),
    published: _published,
    displayOrder: int.tryParse(_order.text.trim()) ?? 0,
  );

  void _toast(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  void _leave() =>
      context.canPop() ? context.pop() : context.go('/manufacturers');

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final r = await ref.read(saveManufacturerUseCaseProvider)(
      SaveManufacturerParams(_build(), id: widget.existing?.manufacturerId),
    );
    if (!mounted) return;
    switch (r) {
      case Ok():
        ref.invalidate(manufacturersListProvider);
        if (_editing) {
          ref.invalidate(
            manufacturerDetailProvider(widget.existing!.manufacturerId),
          );
        }
        _toast(_editing ? 'Brand saved' : 'Brand created');
        _leave();
      case Err(:final failure):
        setState(() {
          _saving = false;
          _failure = failure;
        });
    }
  }

  Future<void> _delete() async {
    final m = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete brand',
      message: '"${m.name}" leaves the store and the admin lists.',
      confirm: 'Delete',
    )) {
      return;
    }
    setState(() => _saving = true);
    final r = await ref.read(deleteManufacturerUseCaseProvider)(
      m.manufacturerId,
    );
    if (!mounted) return;
    switch (r) {
      case Ok():
        ref.invalidate(manufacturersListProvider);
        _toast('Brand deleted');
        context.go('/manufacturers');
      case Err(:final failure):
        setState(() => _saving = false);
        _toast(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _leave),
        title: Text(_editing ? 'Edit brand' : 'New brand'),
        actions: [
          if (_editing)
            PopupMenuButton<String>(
              enabled: !_saving,
              onSelected: (_) => _delete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Delete')),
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(Gap.md),
              children: [
                if (_failure != null) FailureBanner(_failure!),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Gap.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Gap.sm,
                      children: [
                        TextFormField(
                          controller: _name,
                          maxLength: 400,
                          decoration: const InputDecoration(
                            labelText: 'Name *',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                        TextFormField(
                          controller: _seName,
                          maxLength: 400,
                          decoration: InputDecoration(
                            labelText: 'URL slug',
                            helperText: _editing
                                ? 'Must be unused by any product, category or brand'
                                : 'Left blank, made from the name',
                          ),
                        ),
                        TextFormField(
                          controller: _description,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            labelText: 'Description (HTML)',
                          ),
                        ),
                        TextFormField(
                          controller: _picture,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Picture URL',
                          ),
                        ),
                        TextFormField(
                          controller: _order,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Display order',
                            helperText: 'Lowest first',
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            return t.isEmpty || int.tryParse(t) != null
                                ? null
                                : 'Whole number';
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Published'),
                          value: _published,
                          onChanged: (v) => setState(() => _published = v),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
