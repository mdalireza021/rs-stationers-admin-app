import 'package:flutter/material.dart';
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
