import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../../pictures/presentation/widgets/picture_field.dart';
import '../../domain/entities/push.dart';
import '../../domain/usecases/push_use_cases.dart';
import '../providers/push_providers.dart';
import '../widgets/push_item_fields.dart';
import '../widgets/push_widgets.dart';

/// Creates a campaign template ([templateId] null) or edits one.
class PushTemplateFormScreen extends ConsumerWidget {
  const PushTemplateFormScreen({super.key, this.templateId});
  final int? templateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = templateId;
    if (id == null) return const _TemplateForm();
    return ref
        .watch(pushTemplateDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit template')),
            body: const FormSkeleton(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit template')),
            body: ErrorState(
              error: e,
              onRetry: () => ref.invalidate(pushTemplateDetailProvider(id)),
            ),
          ),
          data: (t) => _TemplateForm(existing: t),
        );
  }
}

class _TemplateForm extends ConsumerStatefulWidget {
  const _TemplateForm({this.existing});
  final PushTemplate? existing;

  @override
  ConsumerState<_TemplateForm> createState() => _TemplateFormState();
}

class _TemplateFormState extends ConsumerState<_TemplateForm>
    with FormSubmitMixin<_TemplateForm> {
  late final PushTemplateInput _src =
      widget.existing?.input ??
      const PushTemplateInput(name: '', title: '', body: '');
  late final _name = TextEditingController(text: _src.name);
  late final _title = TextEditingController(text: _src.title);
  late final _body = TextEditingController(text: _src.body);
  late String? _image = _src.imageUrl;
  late int _itemType = _src.itemType;
  late int? _itemId = _src.itemId;

  bool get _editing => widget.existing != null;

  @override
  String get fallbackLocation => '/push';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'title',
    'body',
    'imageUrl',
    'itemType',
    'itemId',
  ];

  @override
  void dispose() {
    for (final c in [_name, _title, _body]) {
      c.dispose();
    }
    super.dispose();
  }

  PushTemplateInput _build() => PushTemplateInput(
    name: _name.text.trim(),
    title: _title.text.trim(),
    body: _body.text.trim(),
    imageUrl: _image,
    itemType: _itemType,
    itemId: _itemId,
  );

  Future<void> _save() => submit(
    () => ref.read(savePushTemplateUseCaseProvider)(
      SavePushTemplateParams(_build(), id: widget.existing?.templateId),
    ),
    successMessage: _editing ? 'Push template saved' : 'Push template created',
    onSuccess: (_) {
      ref.invalidate(pushTemplatesProvider);
      if (_editing) {
        ref.invalidate(pushTemplateDetailProvider(widget.existing!.templateId));
      }
    },
  );

  Future<void> _delete() async {
    final t = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete template',
      message:
          '"${t.input.name}" is removed. Pushes already sent are not affected.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    final r = await runBusy(
      () => ref.read(deletePushTemplateUseCaseProvider)(t.templateId),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case Ok():
        ref.invalidate(pushTemplatesProvider);
        AppToast.success(context, 'Push template deleted');
        context.go('/push');
      case Err(:final failure):
        AppToast.error(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AppFormScaffold(
      section: 'Push notifications',
      title: _editing ? 'Edit template' : 'New template',
      subtitle: existing?.updatedAt == null
          ? null
          : 'Last updated ${formatDhakaDateTime(existing!.updatedAt)}',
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
          title: 'Template',
          columns: 1,
          children: [
            AppTextField(
              controller: _name,
              label: 'Name',
              required: true,
              maxLength: 100,
              helper: 'Only for admins to find it; customers never see it',
              serverError: fieldError('name'),
              onChanged: (_) => clearFieldError('name'),
            ),
          ],
        ),
        FormSection(
          title: 'Message',
          columns: 1,
          description: 'Sent as written: campaigns have no placeholders.',
          children: [
            AppTextField(
              controller: _title,
              label: 'Title',
              required: true,
              maxLength: 100,
              serverError: fieldError('title'),
              onChanged: (_) {
                clearFieldError('title');
                setState(() {});
              },
            ),
            AppTextField(
              controller: _body,
              label: 'Message',
              required: true,
              maxLength: 500,
              maxLines: 4,
              minLines: 2,
              serverError: fieldError('body'),
              onChanged: (_) {
                clearFieldError('body');
                setState(() {});
              },
            ),
            PlaceholderWarning(texts: [_title.text, _body.text]),
            PictureField(
              label: 'Picture (optional)',
              url: _image,
              enabled: !saving,
              errorText: fieldError('imageUrl'),
              onBusyChanged: setUploading,
              onChanged: (u) {
                setState(() => _image = u);
                clearFieldError('imageUrl');
                markDirty();
              },
            ),
            PushPreview(title: _title.text, body: _body.text, imageUrl: _image),
          ],
        ),
        FormSection(
          title: 'Opens',
          columns: 1,
          children: [
            PushItemFields(
              itemType: _itemType,
              itemId: _itemId,
              enabled: !saving,
              typeError: fieldError('itemType'),
              idError: fieldError('itemId'),
              onChanged: (type, id) {
                setState(() {
                  _itemType = type;
                  _itemId = id;
                });
                clearFieldError('itemType');
                clearFieldError('itemId');
                markDirty();
              },
            ),
          ],
        ),
      ],
    );
  }
}
