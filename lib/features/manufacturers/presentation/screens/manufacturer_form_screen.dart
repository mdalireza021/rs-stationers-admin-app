import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/manufacturer_detail.dart';
import '../../domain/usecases/manufacturer_use_cases.dart';
import '../../../pictures/presentation/widgets/picture_field.dart';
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
            body: const FormSkeleton(),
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

class _BrandFormState extends ConsumerState<_BrandForm>
    with FormSubmitMixin<_BrandForm> {
  late final ManufacturerInput _src =
      widget.existing?.input ?? const ManufacturerInput(name: '');
  late final _name = TextEditingController(text: _src.name);
  late final _seName = TextEditingController(text: _src.seName ?? '');
  late final _description = TextEditingController(text: _src.description ?? '');
  late final _picture = TextEditingController(text: _src.pictureUrl ?? '');
  late final _order = TextEditingController(text: '${_src.displayOrder}');
  late bool _published = _src.published;

  bool get _editing => widget.existing != null;

  @override
  String get fallbackLocation => '/manufacturers';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'seName',
    'description',
    'pictureUrl',
    'displayOrder',
  ];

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

  Future<void> _save() => submit(
    () => ref.read(saveManufacturerUseCaseProvider)(
      SaveManufacturerParams(_build(), id: widget.existing?.manufacturerId),
    ),
    successMessage: _editing ? 'Brand saved' : 'Brand created',
    onSuccess: (_) {
      ref.invalidate(manufacturersListProvider);
      if (_editing) {
        ref.invalidate(
          manufacturerDetailProvider(widget.existing!.manufacturerId),
        );
      }
    },
  );

  Future<void> _delete() async {
    final m = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete brand',
      message: '"${m.name}" leaves the store and the admin lists.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    final r = await runBusy(
      () => ref.read(deleteManufacturerUseCaseProvider)(m.manufacturerId),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case Ok():
        ref.invalidate(manufacturersListProvider);
        AppToast.success(context, 'Brand deleted');
        context.go('/manufacturers');
      case Err(:final failure):
        AppToast.error(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScaffold(
      section: 'Brands',
      title: _editing ? 'Edit brand' : 'New brand',
      formKey: formKey,
      saving: saving,
      uploading: uploading,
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
          children: [
            AppTextField(
              controller: _name,
              label: 'Name',
              required: true,
              maxLength: 400,
              serverError: fieldError('name'),
              onChanged: (_) => clearFieldError('name'),
            ),
            AppTextField(
              controller: _seName,
              label: 'URL slug',
              maxLength: 400,
              serverError: fieldError('seName'),
              onChanged: (_) => clearFieldError('seName'),
              helper: _editing
                  ? 'Must be unused by any product, category or brand'
                  : 'Left blank, made from the name',
            ),
            FormFull(
              AppTextField(
                controller: _description,
                label: 'Description (HTML)',
                maxLines: 5,
                minLines: 3,
                serverError: fieldError('description'),
              ),
            ),
          ],
        ),
        FormSection(
          title: 'Display',
          children: [
            FormFull(
              PictureField(
                url: _picture.text.trim().isEmpty ? null : _picture.text.trim(),
                enabled: !saving,
                errorText: fieldError('pictureUrl'),
                onBusyChanged: setUploading,
                onChanged: (u) {
                  setState(() => _picture.text = u ?? '');
                  clearFieldError('pictureUrl');
                  markDirty();
                },
              ),
            ),
            IntField(
              controller: _order,
              label: 'Display order',
              helper: 'Lowest first',
              serverError: fieldError('displayOrder'),
            ),
            SwitchField(
              label: 'Published',
              description: 'Shown in the store',
              value: _published,
              onChanged: (v) {
                setState(() => _published = v);
                markDirty();
              },
            ),
          ],
        ),
      ],
    );
  }
}
