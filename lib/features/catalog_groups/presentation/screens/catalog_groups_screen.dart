import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/catalog_group.dart';
import '../providers/catalog_groups_providers.dart';

StatusBadge activeBadge(bool active) => StatusBadge(
  active ? 'Active' : 'Inactive',
  tone: active ? BadgeTone.success : BadgeTone.neutral,
);

/// The brand or category list.
class CatalogGroupsScreen extends StatelessWidget {
  const CatalogGroupsScreen({super.key, required this.kind});
  final GroupKind kind;

  @override
  Widget build(BuildContext context) {
    void open(CatalogGroup g) => context.push('${kind.route}/${g.id}');
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('${kind.route}/new'),
        icon: const Icon(Icons.add),
        label: Text('New ${kind.label.toLowerCase()}'),
      ),
      body: PagedListScreen<CatalogGroup>(
        key: ValueKey(kind),
        provider: catalogGroupListProvider(kind),
        searchHint: 'Search ${kind.plural.toLowerCase()} by name',
        emptyMessage: 'No ${kind.plural.toLowerCase()} yet',
        filters: const [
          FilterSpec(
            key: 'status',
            label: 'Status',
            options: {'ACTIVE': 'Active', 'INACTIVE': 'Inactive'},
          ),
        ],
        onRowTap: open,
        columns: [
          TableColumnSpec.text<CatalogGroup>(
            'Name',
            (g) => g.name,
            flex: 4,
            strong: true,
          ),
          TableColumnSpec.text<CatalogGroup>(
            'Slug',
            (g) => '/${g.slug ?? ''}',
            flex: 4,
          ),
          TableColumnSpec.text<CatalogGroup>(
            'Order',
            (g) => '${g.displayOrder}',
            flex: 1,
          ),
          TableColumnSpec<CatalogGroup>(
            'Status',
            (_, g) => activeBadge(g.active),
            flex: 2,
          ),
        ],
        itemBuilder: (context, g) => ListCard(
          onTap: () => open(g),
          title: g.name,
          subtitle: '/${g.slug ?? ''}',
          trailing: activeBadge(g.active),
        ),
      ),
    );
  }
}
