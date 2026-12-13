import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/category_detail.dart';
import '../../domain/entities/category_summary.dart';
import '../../domain/usecases/category_use_cases.dart';
import '../../../pictures/presentation/widgets/picture_field.dart';
import '../providers/categories_providers.dart';

/// Creates a category ([categoryId] null) or edits one.
class CategoryFormScreen extends ConsumerWidget {
  const CategoryFormScreen({super.key, this.categoryId});
  final int? categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = categoryId;
    if (id == null) return const _CategoryForm();
    return ref
        .watch(categoryDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit category')),
            body: const FormSkeleton(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit category')),
            body: ErrorState(
              error: e,
              onRetry: () => ref.invalidate(categoryDetailProvider(id)),
            ),
          ),
          data: (c) => _CategoryForm(existing: c),
        );
  }
}

/// The ids of [rootId] and everything below it, so a category cannot be moved
/// under itself.
Set<int> categoryBranch(List<CategorySummary> all, int rootId) {
  final out = {rootId};
  var grew = true;
  while (grew) {
    grew = false;
    for (final c in all) {
      if (c.parentCategoryId != null &&
          out.contains(c.parentCategoryId) &&
          out.add(c.categoryId)) {
        grew = true;
      }
    }
  }
  return out;
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({this.existing});
  final CategoryDetail? existing;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm>
    with FormSubmitMixin<_CategoryForm> {
  late final CategoryInput _src =
      widget.existing?.input ?? const CategoryInput(name: '');
  late final _name = TextEditingController(text: _src.name);
  late final _seName = TextEditingController(text: _src.seName ?? '');
  late final _description = TextEditingController(text: _src.description ?? '');
  late final _picture = TextEditingController(text: _src.pictureUrl ?? '');
  late final _order = TextEditingController(text: '${_src.displayOrder}');
  late int? _parent = _src.parentCategoryId;
  late bool _published = _src.published;
  late bool _home = _src.showOnHomepage;
  late bool _topMenu = _src.includeInTopMenu;

  bool get _editing => widget.existing != null;

  @override
  String get fallbackLocation => '/categories';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'seName',
    'description',
    'parentCategoryId',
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

  CategoryInput _build() => CategoryInput(
    name: _name.text.trim(),
    seName: _text(_seName),
    description: _text(_description),
    parentCategoryId: _parent,
    pictureUrl: _text(_picture),
    published: _published,
    displayOrder: int.tryParse(_order.text.trim()) ?? 0,
    showOnHomepage: _home,
    includeInTopMenu: _topMenu,
  );

  void _set(VoidCallback change) {
    setState(change);
    markDirty();
  }

  Future<void> _save() => submit(
    () => ref.read(saveCategoryUseCaseProvider)(
      SaveCategoryParams(_build(), id: widget.existing?.categoryId),
    ),
    successMessage: _editing ? 'Category saved' : 'Category created',
    onSuccess: (_) {
      ref.invalidate(categoriesListProvider);
      if (_editing) {
        ref.invalidate(categoryDetailProvider(widget.existing!.categoryId));
      }
    },
  );

  Future<void> _delete() async {
    final c = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete category',
      message:
          '"${c.name}" leaves the store. Its subcategories move up to its parent, and products no longer list it.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    final r = await runBusy(
      () => ref.read(deleteCategoryUseCaseProvider)(c.categoryId),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case Ok():
        ref.invalidate(categoriesListProvider);
        AppToast.success(context, 'Category deleted');
        context.go('/categories');
      case Err(:final failure):
        AppToast.error(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesListProvider).valueOrNull;
    final blocked = _editing && all != null
        ? categoryBranch(all, widget.existing!.categoryId)
        : <int>{};
    final options = [
      for (final c in all ?? const <CategorySummary>[])
        if (!blocked.contains(c.categoryId)) c,
    ];
    // A parent that is no longer listed (deleted meanwhile) cannot be shown.
    final parentValue = options.any((c) => c.categoryId == _parent)
        ? _parent
        : null;

    return AppFormScaffold(
      section: 'Categories',
      title: _editing ? 'Edit category' : 'New category',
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
              DropdownButtonFormField<int?>(
                key: ValueKey('parent-${options.length}'),
                initialValue: parentValue,
                isExpanded: true,
                forceErrorText: fieldError('parentCategoryId'),
                decoration: InputDecoration(
                  labelText: 'Parent category',
                  helperText: all == null ? 'Loading…' : null,
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('None (top level)'),
                  ),
                  for (final c in options)
                    DropdownMenuItem(value: c.categoryId, child: Text(c.name)),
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
              helper: 'Lowest first among siblings',
              serverError: fieldError('displayOrder'),
            ),
            SwitchField(
              label: 'Published',
              description: 'Hiding a category hides its subcategories too',
              value: _published,
              onChanged: (v) => _set(() => _published = v),
            ),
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
        ),
      ],
    );
  }
}
