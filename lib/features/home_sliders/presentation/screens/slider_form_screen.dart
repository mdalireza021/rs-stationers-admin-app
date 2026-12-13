import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_groups/domain/entities/catalog_group.dart';
import '../../../catalog_groups/presentation/providers/catalog_groups_providers.dart';
import '../../../catalog_products/domain/entities/catalog_product.dart';
import '../../../catalog_products/presentation/providers/catalog_products_providers.dart';
import '../../../pictures/presentation/widgets/picture_field.dart';
import '../../../topics/presentation/providers/topics_providers.dart';
import '../../domain/entities/slider_detail.dart';
import '../../domain/usecases/slider_use_cases.dart';
import '../providers/home_sliders_providers.dart';
import '../widgets/slide_status_badge.dart';

/// Creates a slide ([sliderId] null) or edits one.
class SliderFormScreen extends ConsumerWidget {
  const SliderFormScreen({super.key, this.sliderId});
  final int? sliderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = sliderId;
    if (id == null) return const _SliderForm();
    return ref
        .watch(homeSliderDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit slide')),
            body: const FormSkeleton(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit slide')),
            body: ErrorState(
              error: e,
              onRetry: () => ref.invalidate(homeSliderDetailProvider(id)),
            ),
          ),
          data: (s) => _SliderForm(existing: s),
        );
  }
}

class _SliderForm extends ConsumerStatefulWidget {
  const _SliderForm({this.existing});
  final SliderDetail? existing;

  @override
  ConsumerState<_SliderForm> createState() => _SliderFormState();
}

class _SliderFormState extends ConsumerState<_SliderForm>
    with FormSubmitMixin<_SliderForm> {
  late final SliderInput _src =
      widget.existing?.input ?? const SliderInput(pictureUrl: '');
  late String? _picture = _src.pictureUrl.isEmpty ? null : _src.pictureUrl;
  late String? _mobilePicture = _src.mobilePictureUrl;
  late final _title = TextEditingController(text: _src.title ?? '');
  late final _url = TextEditingController(text: _src.url ?? '');
  late final _order = TextEditingController(text: '${_src.displayOrder}');
  late SliderLinkType _type = _src.linkType;
  late int? _entityId = _src.entityId;
  String? _entityName;
  late bool _published = _src.published;
  late DateTime? _start = _src.startDate;
  late DateTime? _end = _src.endDate;

  bool get _editing => widget.existing != null;

  @override
  String get fallbackLocation => '/sliders';

  @override
  Iterable<String> get serverFieldKeys => const [
    'pictureUrl',
    'mobilePictureUrl',
    'title',
    'linkType',
    'entityId',
    'url',
    'displayOrder',
    'published',
    'startDate',
    'endDate',
  ];

  @override
  void initState() {
    super.initState();
    if (_entityId != null && _type.needsEntity) _resolveName();
  }

  @override
  void dispose() {
    for (final c in [_title, _url, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Looks up the name of the linked item for display.
  Future<void> _resolveName() async {
    final id = _entityId!;
    final type = _type;
    final options = await _search(type, '');
    final hit = options.where((o) => o.id == id).firstOrNull;
    String? name = hit?.name;
    if (name == null && type == SliderLinkType.product) {
      try {
        name = (await ref.read(catalogProductProvider(id).future)).name;
      } catch (_) {
        // The name is only a hint; the id is what is saved.
      }
    }
    if (mounted && _entityId == id && _type == type) {
      setState(() => _entityName = name ?? '${type.label} #$id');
    }
  }

  Future<List<EntityOption>> _search(SliderLinkType type, String q) async {
    final query = q.toLowerCase();
    bool match(String name) =>
        query.isEmpty || name.toLowerCase().contains(query);
    switch (type) {
      case SliderLinkType.category:
        final all = await ref.read(
          allCatalogGroupsProvider(GroupKind.category).future,
        );
        return [
          for (final c in all)
            if (c.id != null && match(c.name)) EntityOption(c.id!, c.name),
        ];
      case SliderLinkType.manufacturer:
        final all = await ref.read(
          allCatalogGroupsProvider(GroupKind.brand).future,
        );
        return [
          for (final m in all)
            if (m.id != null && match(m.name)) EntityOption(m.id!, m.name),
        ];
      case SliderLinkType.product:
        final page =
            (await ref
                    .read(catalogProductsRepositoryProvider)
                    .list(
                      ListParams(pageSize: 30, query: q.isEmpty ? null : q),
                    ))
                .getOrThrow();
        return [
          for (final p in page.items)
            EntityOption(
              p.id,
              p.name,
              subtitle: p.status == ProductStatus.active
                  ? null
                  : '${p.status.label} (hidden)',
            ),
        ];
      case SliderLinkType.topic:
        final page = (await ref.read(getTopicsUseCaseProvider)(
          ListParams(pageSize: 30, query: q.isEmpty ? null : q),
        )).getOrThrow();
        return [
          for (final t in page.items)
            EntityOption(t.topicId, t.title, subtitle: t.systemName),
        ];
      case SliderLinkType.none || SliderLinkType.url:
        return const [];
    }
  }

  Future<void> _chooseEntity() async {
    final picked = await showEntityPicker(
      context,
      title: 'Choose a ${_type.label.toLowerCase()}',
      selectedId: _entityId,
      search: (q) => _search(_type, q),
    );
    if (picked == null) return;
    setState(() {
      _entityId = picked.id;
      _entityName = picked.name;
    });
    clearFieldError('entityId');
    markDirty();
  }

  void _set(VoidCallback change) {
    setState(change);
    markDirty();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  SliderInput _build() => SliderInput(
    pictureUrl: _picture ?? '',
    mobilePictureUrl: _mobilePicture,
    title: _text(_title),
    linkType: _type,
    entityId: _type.needsEntity ? _entityId : null,
    url: _type.needsUrl ? _text(_url) : null,
    displayOrder: int.tryParse(_order.text.trim()) ?? 0,
    published: _published,
    startDate: _start,
    endDate: _end,
  );

  String? get _dateError {
    final s = _start, e = _end;
    if (s != null && e != null && !e.isAfter(s)) {
      return 'Must be after the start';
    }
    return null;
  }

  Future<void> _save() => submit(
    () => ref.read(saveSliderUseCaseProvider)(
      SaveSliderParams(_build(), id: widget.existing?.sliderId),
    ),
    successMessage: _editing ? 'Slide saved' : 'Slide created',
    onSuccess: (_) {
      ref.invalidate(homeSlidersListProvider);
      if (_editing) {
        ref.invalidate(homeSliderDetailProvider(widget.existing!.sliderId));
      }
    },
  );

  Future<void> _delete() async {
    final s = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete slide',
      message:
          '"${s.input.title ?? 'Slide #${s.sliderId}'}" leaves the home page. This cannot be undone.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    final r = await runBusy(
      () => ref.read(deleteSliderUseCaseProvider)(s.sliderId),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case Ok():
        ref.invalidate(homeSlidersListProvider);
        AppToast.success(context, 'Slide deleted');
        context.go('/sliders');
      case Err(:final failure):
        AppToast.error(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final existing = widget.existing;
    final status = slideStatus(
      published: _published,
      startDate: _start,
      endDate: _end,
      now: DateTime.now().toUtc(),
    );

    return AppFormScaffold(
      section: 'Home sliders',
      title: _editing ? 'Edit slide' : 'New slide',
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
          title: 'Pictures',
          description: 'A wide desktop picture, about 1920 × 600. Phones show it too unless you add a phone picture.',
          children: [
            FormField<String>(
              key: const ValueKey('picture'),
              validator: (_) =>
                  (_picture ?? '').isEmpty ? 'Add a desktop picture' : null,
              builder: (field) => PictureField(
                label: 'Desktop picture *',
                url: _picture,
                enabled: !saving,
                errorText: field.errorText ?? fieldError('pictureUrl'),
                onBusyChanged: setUploading,
                onChanged: (u) {
                  _set(() => _picture = u);
                  clearFieldError('pictureUrl');
                  field.didChange(u);
                },
              ),
            ),
            PictureField(
              label: 'Phone picture',
              url: _mobilePicture,
              enabled: !saving,
              errorText: fieldError('mobilePictureUrl'),
              onBusyChanged: setUploading,
              onChanged: (u) {
                _set(() => _mobilePicture = u);
                clearFieldError('mobilePictureUrl');
              },
            ),
          ],
        ),
        FormSection(
          title: 'Content',
          children: [
            FormFull(
              AppTextField(
                controller: _title,
                label: 'Title',
                maxLength: 400,
                helper: "The caption and the picture's alternative text",
                serverError: fieldError('title'),
                onChanged: (_) => clearFieldError('title'),
              ),
            ),
          ],
        ),
        FormSection(
          title: 'Link',
          columns: 1,
          children: [
            Text('Opens', style: text.labelLarge),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (final t in SliderLinkType.values)
                  ChoiceChip(
                    label: Text(t.label),
                    selected: _type == t,
                    onSelected: saving
                        ? null
                        : (_) => _set(() {
                            if (_type != t) {
                              _entityId = null;
                              _entityName = null;
                            }
                            _type = t;
                            clearFieldError('linkType');
                          }),
                  ),
              ],
            ),
            if (_type.needsEntity)
              FormField<int>(
                key: ValueKey('entity-${_type.name}'),
                validator: (_) => _entityId == null
                    ? 'Choose a ${_type.label.toLowerCase()}'
                    : null,
                builder: (field) => FieldShell(
                  label: _type.label,
                  required: true,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      helperText:
                          'A hidden ${_type.label.toLowerCase()} hides this slide too',
                      error: (field.errorText ?? fieldError('entityId')) == null
                          ? null
                          : FieldMessage(
                              (field.errorText ?? fieldError('entityId'))!,
                              error: true,
                            ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _entityId == null
                                ? 'None chosen'
                                : '${_entityName ?? 'Loading…'} · id $_entityId',
                          ),
                        ),
                        TextButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  await _chooseEntity();
                                  field.didChange(_entityId);
                                },
                          child: Text(
                            _entityId == null ? 'Choose…' : 'Change…',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_type.needsUrl)
              AppTextField(
                controller: _url,
                label: 'URL',
                required: true,
                maxLength: 2000,
                keyboardType: TextInputType.url,
                helper: 'An http or https address',
                validator: Validators.url(),
                serverError: fieldError('url'),
                onChanged: (_) => clearFieldError('url'),
              ),
            if (_type == SliderLinkType.none)
              Text(
                'The slide is shown without a link.',
                style: text.bodyMedium,
              ),
          ],
        ),
        FormSection(
          title: 'Schedule & visibility',
          description: 'Times are Dhaka time. Leave them empty to show the slide whenever it is published.',
          children: [
            DateTimeField(
              label: 'Show from',
              value: _start,
              enabled: !saving,
              emptyText: 'When published',
              errorText: fieldError('startDate'),
              onChanged: (v) {
                _set(() => _start = v);
                clearFieldError('startDate');
              },
            ),
            FormField<DateTime>(
              key: const ValueKey('end'),
              validator: (_) => _dateError,
              builder: (field) => DateTimeField(
                label: 'Show until',
                value: _end,
                enabled: !saving,
                emptyText: 'Until unpublished',
                defaultTime: const TimeOfDay(hour: 23, minute: 59),
                errorText:
                    field.errorText ?? _dateError ?? fieldError('endDate'),
                onChanged: (v) {
                  _set(() => _end = v);
                  clearFieldError('endDate');
                  field.didChange(v);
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
              value: _published,
              onChanged: (v) => _set(() => _published = v),
            ),
            FormFull(
              Row(
                children: [
                  Text('Right now: ', style: text.bodyMedium),
                  SlideStatusBadge(status),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
