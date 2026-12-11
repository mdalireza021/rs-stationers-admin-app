/// A brand or a category of the new catalog; the two share almost every field.
enum GroupKind {
  brand('Brand', 'Brands', '/manufacturers'),
  category('Category', 'Categories', '/categories');

  const GroupKind(this.label, this.plural, this.route);
  final String label, plural, route;
}

class CatalogGroup {
  const CatalogGroup({
    this.id,
    required this.name,
    this.slug,
    this.description,
    this.imageUrl,
    this.active = true,
    this.displayOrder = 0,
    this.metaTitle,
    this.metaDescription,
    this.metaKeywords,
    this.parentId,
    this.showOnHomepage = false,
    this.includeInTopMenu = false,
  });

  /// Null before it is saved.
  final int? id;
  final String name;
  final String? slug, description, imageUrl;
  final bool active;
  final int displayOrder;
  final String? metaTitle, metaDescription, metaKeywords;

  /// Categories only.
  final int? parentId;
  final bool showOnHomepage, includeInTopMenu;
}
