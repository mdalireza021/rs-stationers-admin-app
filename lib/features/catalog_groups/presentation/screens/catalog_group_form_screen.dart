import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/widgets.dart';
import '../../../pictures/presentation/widgets/picture_field.dart';
import '../../domain/entities/catalog_group.dart';
import '../providers/catalog_groups_providers.dart';
import '../../../languages/domain/entities/language.dart';
import '../../../languages/presentation/widgets/translate_action.dart';

/// Creates a brand or category ([id] null) or edits one.
class CatalogGroupFormScreen extends ConsumerWidget {
  const CatalogGroupFormScreen({
    super.key,
    required this.kind,
    this.id,
    this.parentId,
  });
  final GroupKind kind;
  final int? id;

  /// The parent a new subcategory starts under.
  final int? parentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return _GroupForm(kind: kind, parentId: parentId);
    final provider = catalogGroupProvider((kind: kind, id: id));
    final title = 'Edit ${kind.label.toLowerCase()}';
    return ref
        .watch(provider)
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: const FormSkeleton(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: ErrorState(error: e, onRetry: () => ref.invalidate(provider)),
          ),
          data: (g) => _GroupForm(key: ValueKey(g.id), kind: kind, existing: g),
        );
  }
}

/// The ids of [rootId] and everything below it, so a category cannot be moved
/// under itself.
Set<int> categoryBranch(List<CatalogGroup> all, int rootId) {
  final out = {rootId};
  var grew = true;
  while (grew) {
    grew = false;
    for (final c in all) {
      if (out.contains(c.parentId) && out.add(c.id!)) grew = true;
    }
  }
  return out;
}

class _GroupForm extends ConsumerStatefulWidget {
  const _GroupForm({
    super.key,
    required this.kind,
    this.existing,
    this.parentId,
  });
  final GroupKind kind;
  final CatalogGroup? existing;
  final int? parentId;

  @override
  ConsumerState<_GroupForm> createState() => _GroupFormState();
}

class _GroupFormState extends ConsumerState<_GroupForm>
    with FormSubmitMixin<_GroupForm> {
  late final CatalogGroup _src =
      widget.existing ?? CatalogGroup(name: '', parentId: widget.parentId);
  late final _name = TextEditingController(text: _src.name);
  late final _slug = TextEditingController(text: _src.slug);
  late final _description = TextEditingController(text: _src.description);
  late final _order = TextEditingController(text: '${_src.displayOrder}');
  late final _metaTitle = TextEditingController(text: _src.metaTitle);
  late final _metaDescription = TextEditingController(
    text: _src.metaDescription,
  );
  late final _metaKeywords = TextEditingController(text: _src.metaKeywords);
  late String? _image = _src.imageUrl;
  late int? _parent = _src.parentId;
  late bool _active = _src.active;
  late bool _home = _src.showOnHomepage;
  late bool _topMenu = _src.includeInTopMenu;

  GroupKind get kind => widget.kind;
  bool get _editing => widget.existing != null;
  bool get _isCategory => kind == GroupKind.category;

  @override
  String get fallbackLocation => kind.route;

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'slug',
    'description',
    'imageUrl',
    'parentId',
    'displayOrder',
  ];

  @override
  void dispose() {
    for (final c in [
      _name,
      _slug,
      _description,
      _order,
      _metaTitle,
      _metaDescription,
      _metaKeywords,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  CatalogGroup _build() => CatalogGroup(
    id: widget.existing?.id,
    name: _name.text.trim(),
    slug: _text(_slug),
    description: _text(_description),
    imageUrl: _image,
    active: _active,
    displayOrder: int.tryParse(_order.text.trim()) ?? 0,
    metaTitle: _text(_metaTitle),
    metaDescription: _text(_metaDescription),
    metaKeywords: _text(_metaKeywords),
    parentId: _parent,
    showOnHomepage: _home,
    includeInTopMenu: _topMenu,
  );

  void _set(VoidCallback change) {
    setState(change);
    markDirty();
  }

  void _refresh() {
    invalidateCatalogGroups(ref, kind);
    if (_editing) {
      ref.invalidate(
        catalogGroupProvider((kind: kind, id: widget.existing!.id!)),
      );
    }
  }

  Future<void> _save() => submit(
    () => ref.read(catalogGroupsRepositoryProvider).save(kind, _build()),
    successMessage: '${kind.label} saved',
    onSuccess: (_) => _refresh(),
  );

  Future<void> _delete() async {
    final g = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete ${kind.label.toLowerCase()}',
      message: _isCategory
          ? '"${g.name}" will be deleted. A category with products or subcategories cannot be deleted.'
          : '"${g.name}" will be deleted. A brand with products cannot be deleted.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    if (!mounted) return;
    final ok = await runAction(
      context,
      ref.read(catalogGroupsRepositoryProvider).delete(kind, g.id!),
      success: '${kind.label} deleted',
    );
    if (!ok || !mounted) return;
    invalidateCatalogGroups(ref, kind);
    context.go(kind.route);
  }

  @override
  Widget build(BuildContext context) {
    final all = _isCategory
        ? ref.watch(allCatalogGroupsProvider(kind)).valueOrNull
        : null;
    final id = widget.existing?.id;
    final blocked = id != null && all != null
        ? categoryBranch(all, id)
        : <int>{};
    final parents = [
      for (final c in all ?? const <CatalogGroup>[])
        if (!blocked.contains(c.id)) c,
    ];
    final children = [
      for (final c in all ?? const <CatalogGroup>[])
        if (id != null && c.parentId == id) c,
    ];

    return AppFormScaffold(
      section: kind.plural,
      title: '${_editing ? 'Edit' : 'New'} ${kind.label.toLowerCase()}',
      formKey: formKey,
      saving: saving,
      uploading: uploading,
      dirty: dirty,
      failure: failure,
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
              kind == GroupKind.brand
                  ? TranslatableEntity.brand
                  : TranslatableEntity.category,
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
            AppTextField(
              controller: _slug,
              label: 'URL slug',
              helper:
                  'Lower-case letters, digits and hyphens. '
                  'Left blank, ${_editing ? 'it stays' : 'made from the name'}',
              autocorrect: false,
              serverError: fieldError('slug'),
              onChanged: (_) => clearFieldError('slug'),
            ),
            if (_isCategory)
              FormFull(
                AppSelectField<int?>(
                  key: ValueKey('parent-${parents.length}'),
                  value: parents.any((c) => c.id == _parent) ? _parent : null,
                  label: 'Parent category',
                  serverError: fieldError('parentId'),
                  hint: all == null ? 'Loading…' : 'None (top level)',
                  options: [
                    const SelectOption(null, 'None (top level)'),
                    for (final c in parents) SelectOption(c.id, c.name),
                  ],
                  onChanged: (v) => _set(() => _parent = v),
                ),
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
                url: _image,
                enabled: !saving,
                errorText: fieldError('imageUrl'),
                onBusyChanged: setUploading,
                onChanged: (u) {
                  _set(() => _image = u);
                  clearFieldError('imageUrl');
                },
              ),
            ),
            IntField(
              controller: _order,
              label: 'Display order',
              serverError: fieldError('displayOrder'),
            ),
            SwitchField(
              label: 'Active',
              value: _active,
              onChanged: (v) => _set(() => _active = v),
            ),
            if (_isCategory) ...[
              SwitchField(
                label: 'Show on homepage',
                value: _home,
                onChanged: (v) => _set(() => _home = v),
              ),
              SwitchField(
                label: 'Include in top menu',
                value: _topMenu,
                onChanged: (v) => _set(() => _topMenu = v),
              ),
            ],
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
        if (_isCategory && id != null)
          FormSection(
            title: 'Subcategories and attributes',
            columns: 1,
            children: [
              for (final c in children)
                ListCard(
                  title: c.name,
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('${kind.route}/${c.id}'),
                ),
              OutlinedButton.icon(
                onPressed: () => context.push('${kind.route}/new?parent=$id'),
                icon: const Icon(Icons.add),
                label: const Text('Add subcategory'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('${kind.route}/$id/attributes'),
                icon: const Icon(Icons.tune_rounded),
                label: const Text('Attributes of this category'),
              ),
            ],
          ),
      ],
    );
  }
}
