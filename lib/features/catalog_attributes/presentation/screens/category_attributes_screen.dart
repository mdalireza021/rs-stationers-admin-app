import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/attribute.dart';
import '../providers/attributes_providers.dart';

/// Which attributes a category offers. Inherited ones are changed at the
/// category they come from.
class CategoryAttributesScreen extends ConsumerWidget {
  const CategoryAttributesScreen({super.key, required this.categoryId});
  final int categoryId;

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    Future<Result<List<CategoryAttribute>>> action,
    String success,
  ) async {
    if (await runAction(context, action, success: success)) {
      ref.invalidate(categoryAttributesProvider(categoryId));
    }
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, {
    required int attributeId,
    required String name,
    CategoryAttribute? current,
    int order = 0,
  }) async {
    final r = await showDialog<(bool, bool, int)>(
      context: context,
      builder: (_) => _AssignDialog(name: name, current: current, order: order),
    );
    if (r == null || !context.mounted) return;
    await _change(
      context,
      ref,
      ref
          .read(attributesRepositoryProvider)
          .assign(
            categoryId,
            attributeId,
            isRequired: r.$1,
            isFilterable: r.$2,
            displayOrder: r.$3,
          ),
      'Saved',
    );
  }

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    List<CategoryAttribute> current,
  ) async {
    final own = {
      for (final c in current)
        if (!c.inherited) c.attribute.id,
    };
    final picked = await showEntityPicker(
      context,
      title: 'Add attribute',
      search: (q) async {
        final page =
            (await ref
                    .read(attributesRepositoryProvider)
                    .list(ListParams(pageSize: 100, query: q)))
                .getOrThrow();
        return [
          for (final a in page.items)
            if (!own.contains(a.id))
              EntityOption(a.id!, a.name, subtitle: a.scope.label),
        ];
      },
    );
    if (picked == null || !context.mounted) return;
    await _edit(
      context,
      ref,
      attributeId: picked.id,
      name: picked.name,
      order: current.length,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(categoryAttributesProvider(categoryId));
    final items = async.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Category attributes')),
      floatingActionButton: items == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _add(context, ref, items),
              icon: const Icon(Icons.add),
              label: const Text('Add attribute'),
            ),
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const ListSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(categoryAttributesProvider(categoryId)),
        ),
        data: (list) => list.isEmpty
            ? const EmptyState(message: 'No attributes yet')
            : ListView(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
                children: [
                  for (final c in list)
                    ListCard(
                      title: c.attribute.name,
                      subtitle: [
                        c.attribute.scope.label,
                        if (c.isRequired) 'Required',
                        if (c.isFilterable) 'Filterable',
                        if (c.inherited) 'Inherited',
                      ].join(' · '),
                      onTap: c.inherited
                          ? () => context.push(
                              '/categories/${c.sourceCategoryId}/attributes',
                            )
                          : () => _edit(
                              context,
                              ref,
                              attributeId: c.attribute.id!,
                              name: c.attribute.name,
                              current: c,
                            ),
                      trailing: c.inherited
                          ? const Icon(Icons.chevron_right_rounded)
                          : IconButton(
                              tooltip: 'Remove ${c.attribute.name}',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => _change(
                                context,
                                ref,
                                ref
                                    .read(attributesRepositoryProvider)
                                    .unassign(categoryId, c.attribute.id!),
                                'Removed',
                              ),
                            ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _AssignDialog extends StatefulWidget {
  const _AssignDialog({required this.name, this.current, required this.order});
  final String name;
  final CategoryAttribute? current;
  final int order;

  @override
  State<_AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends State<_AssignDialog> {
  late bool _required = widget.current?.isRequired ?? false;
  late bool _filterable = widget.current?.isFilterable ?? false;
  late final _order = TextEditingController(
    text: '${widget.current?.displayOrder ?? widget.order}',
  );

  @override
  void dispose() {
    _order.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.name),
    content: SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          SwitchField(
            label: 'Required',
            value: _required,
            onChanged: (v) => setState(() => _required = v),
          ),
          SwitchField(
            label: 'Filterable',
            value: _filterable,
            onChanged: (v) => setState(() => _filterable = v),
          ),
          IntField(controller: _order, label: 'Display order'),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(
          context,
        ).pop((_required, _filterable, int.tryParse(_order.text.trim()) ?? 0)),
        child: const Text('Save'),
      ),
    ],
  );
}
