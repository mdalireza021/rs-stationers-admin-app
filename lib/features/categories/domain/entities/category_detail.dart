/// What the form edits, and what create/replace send.
class CategoryInput {
  const CategoryInput({
    required this.name,
    this.seName,
    this.description,
    this.parentCategoryId,
    this.pictureUrl,
    this.published = true,
    this.displayOrder = 0,
    this.showOnHomepage = false,
    this.includeInTopMenu = true,
  });

  final String name;
  final String? seName;
  final String? description;
  final int? parentCategoryId;
  final String? pictureUrl;
  final bool published;
  final int displayOrder;
  final bool showOnHomepage;
  final bool includeInTopMenu;
}

class CategoryDetail {
  const CategoryDetail({required this.categoryId, required this.input});
  final int categoryId;
  final CategoryInput input;

  String get name => input.name;
}
