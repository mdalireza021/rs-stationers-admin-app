import '../../domain/entities/category_detail.dart';

CategoryDetail categoryDetailFromJson(Map<String, dynamic> j) => CategoryDetail(
  categoryId: (j['categoryId'] as num).toInt(),
  input: CategoryInput(
    name: j['name'] as String,
    seName: j['seName'] as String?,
    description: j['description'] as String?,
    parentCategoryId: (j['parentCategoryId'] as num?)?.toInt(),
    pictureUrl: j['pictureUrl'] as String?,
    published: (j['published'] as bool?) ?? true,
    displayOrder: (j['displayOrder'] as num?)?.toInt() ?? 0,
    showOnHomepage: (j['showOnHomepage'] as bool?) ?? false,
    includeInTopMenu: (j['includeInTopMenu'] as bool?) ?? true,
  ),
);

Map<String, dynamic> categoryInputToJson(CategoryInput c) => {
  'name': c.name,
  'seName': c.seName,
  'description': c.description,
  'parentCategoryId': c.parentCategoryId,
  'pictureUrl': c.pictureUrl,
  'published': c.published,
  'displayOrder': c.displayOrder,
  'showOnHomepage': c.showOnHomepage,
  'includeInTopMenu': c.includeInTopMenu,
};
