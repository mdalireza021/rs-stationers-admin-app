import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/category_detail.dart';
import '../../domain/entities/category_summary.dart';
import '../../domain/usecases/category_use_cases.dart';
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
            body: const SkeletonList(),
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

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  final _key = GlobalKey<FormState>();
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

  void _toast(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  void _leave() => context.canPop() ? context.pop() : context.go('/categories');

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final r = await ref.read(saveCategoryUseCaseProvider)(
      SaveCategoryParams(_build(), id: widget.existing?.categoryId),
    );
    if (!mounted) return;
    switch (r) {
      case Ok():
        ref.invalidate(categoriesListProvider);
        if (_editing) {
          ref.invalidate(categoryDetailProvider(widget.existing!.categoryId));
        }
        _toast(_editing ? 'Category saved' : 'Category created');
        _leave();
      case Err(:final failure):
        setState(() {
          _saving = false;
          _failure = failure;
        });
    }
  }

  Future<void> _delete() async {
    final c = widget.existing!;
    if (!await confirmDialog(
      context,
      title: 'Delete category',
      message:
          '"${c.name}" leaves the store. Its subcategories move up to its parent, and products no longer list it.',
      confirm: 'Delete',
    )) {
      return;
    }
    setState(() => _saving = true);
    final r = await ref.read(deleteCategoryUseCaseProvider)(c.categoryId);
    if (!mounted) return;
    switch (r) {
      case Ok():
        ref.invalidate(categoriesListProvider);
        _toast('Category deleted');
        context.go('/categories');
      case Err(:final failure):
        setState(() => _saving = false);
        _toast(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesListProvider).value;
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

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _leave),
        title: Text(_editing ? 'Edit category' : 'New category'),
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
                if (_failure != null) _ErrorBanner(_failure!),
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
                        DropdownButtonFormField<int?>(
                          key: ValueKey('parent-${options.length}'),
                          initialValue: parentValue,
                          isExpanded: true,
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
                              DropdownMenuItem(
                                value: c.categoryId,
                                child: Text(c.name),
                              ),
                          ],
                          onChanged: (v) => setState(() => _parent = v),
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
                            helperText: 'Lowest first among siblings',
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
                          subtitle: const Text(
                            'Hiding a category hides its subcategories too',
                          ),
                          value: _published,
                          onChanged: (v) => setState(() => _published = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Show on homepage'),
                          value: _home,
                          onChanged: (v) => setState(() => _home = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Include in top menu'),
                          value: _topMenu,
                          onChanged: (v) => setState(() => _topMenu = v),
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.failure);
  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: Gap.md),
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: s.errorContainer,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            failure.message,
            style: TextStyle(
              color: s.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final d in failure.details)
            Text('• $d', style: TextStyle(color: s.onErrorContainer)),
        ],
      ),
    );
  }
}
