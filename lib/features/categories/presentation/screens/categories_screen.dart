import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/category_summary.dart';
import '../providers/categories_providers.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/categories/new'),
        icon: const Icon(Icons.add),
        label: const Text('New category'),
      ),
      body: SimpleListScreen<CategorySummary>(
        provider: categoriesListProvider,
        onRowTap: (c) => context.push('/categories/${c.categoryId}'),
        columns: [
          TableColumnSpec.text<CategorySummary>(
            'Name',
            (c) => c.name,
            flex: 4,
            strong: true,
          ),
          TableColumnSpec.text<CategorySummary>(
            'Slug',
            (c) => '/${c.seName}',
            flex: 4,
          ),
          TableColumnSpec.text<CategorySummary>(
            'Parent',
            (c) => c.parentCategoryId == null ? '—' : '#${c.parentCategoryId}',
            flex: 2,
          ),
          TableColumnSpec<CategorySummary>(
            'State',
            (_, c) => StatusBadge(
              c.published ? 'Published' : 'Hidden',
              tone: c.published ? BadgeTone.success : BadgeTone.neutral,
            ),
            flex: 2,
          ),
        ],
        itemBuilder: (context, item) => ListCard(
          onTap: () => context.push('/categories/${item.categoryId}'),
          title: item.name,
          subtitle:
              '/${item.seName}${item.parentCategoryId == null ? '' : ' · child of #${item.parentCategoryId}'}',

          trailing: StatusBadge(
            item.published ? 'Published' : 'Hidden',
            tone: item.published ? BadgeTone.success : BadgeTone.neutral,
          ),
        ),
      ),
    );
  }
}
