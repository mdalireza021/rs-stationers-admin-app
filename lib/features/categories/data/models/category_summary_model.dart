import '../../domain/entities/category_summary.dart';

class CategorySummaryModel extends CategorySummary {
  const CategorySummaryModel({
    required super.categoryId,
    required super.name,
    required super.seName,
    required super.parentCategoryId,
    required super.published,
    required super.displayOrder,
    required super.showOnHomepage,
    required super.includeInTopMenu,
  });

  factory CategorySummaryModel.fromJson(Map<String, dynamic> j) =>
      CategorySummaryModel(
        categoryId: (j['categoryId'] as num).toInt(),
        name: j['name'] as String,
        seName: j['seName'] as String,
        parentCategoryId: (j['parentCategoryId'] as num?)?.toInt(),
        published: j['published'] as bool? ?? false,
        displayOrder: (j['displayOrder'] as num).toInt(),
        showOnHomepage: j['showOnHomepage'] as bool? ?? false,
        includeInTopMenu: j['includeInTopMenu'] as bool? ?? false,
      );
}
