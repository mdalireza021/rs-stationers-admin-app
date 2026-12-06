import 'package:flutter/material.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/category_summary.dart';
import '../providers/categories_providers.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SimpleListScreen<CategorySummary>(
      provider: categoriesListProvider,
      itemBuilder: (context, item) => ListCard(
        title: item.name,
        subtitle:
            '/${item.seName}${item.parentCategoryId == null ? '' : ' · child of #${item.parentCategoryId}'}',

        trailing: StatusBadge(
          item.published ? 'Published' : 'Hidden',
          tone: item.published ? BadgeTone.success : BadgeTone.neutral,
        ),
      ),
    );
  }
}
