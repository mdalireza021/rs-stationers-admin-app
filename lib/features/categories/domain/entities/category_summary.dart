class CategorySummary {
  const CategorySummary({
    required this.categoryId,
    required this.name,
    required this.seName,
    required this.parentCategoryId,
    required this.published,
    required this.displayOrder,
    required this.showOnHomepage,
    required this.includeInTopMenu,
  });

  final int categoryId;
  final String name;
  final String seName;
  final int? parentCategoryId;
  final bool published;
  final int displayOrder;
  final bool showOnHomepage;
  final bool includeInTopMenu;
}
