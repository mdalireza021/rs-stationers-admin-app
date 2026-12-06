/// Pictures, specifications, attributes and combinations of a product.
///
/// The admin API replaces the whole product on save, so these are carried
/// through exactly as the server sent them. The form edits only the core
/// fields; anything here survives an edit untouched.
class ProductCatalogData {
  const ProductCatalogData({
    this.pictures = const [],
    this.specifications = const [],
    this.attributes = const [],
    this.combinations = const [],
  });

  final List<Map<String, dynamic>> pictures;
  final List<Map<String, dynamic>> specifications;
  final List<Map<String, dynamic>> attributes;
  final List<Map<String, dynamic>> combinations;

  bool get hasCombinations => combinations.isNotEmpty;
}

/// What the form edits, and what create/replace send.
class ProductInput {
  const ProductInput({
    required this.name,
    required this.price,
    this.seName,
    this.shortDescription,
    this.fullDescription,
    this.sku,
    this.oldPrice,
    this.orderMinimumQuantity = 1,
    this.orderMaximumQuantity = 10000,
    this.disableBuyButton = false,
    this.isFreeShipping = false,
    this.deliveryDate,
    this.categoryIds = const [],
    this.manufacturerIds = const [],
    this.tags = const [],
    this.showOnHomepage = false,
    this.markAsNew = false,
    this.displayOrder = 0,
    this.published,
    this.stockQuantity,
    this.catalog = const ProductCatalogData(),
  });

  final String name;
  final double price;
  final String? seName;
  final String? shortDescription;
  final String? fullDescription;
  final String? sku;
  final double? oldPrice;
  final int orderMinimumQuantity;
  final int orderMaximumQuantity;
  final bool disableBuyButton;
  final bool isFreeShipping;
  final String? deliveryDate;
  final List<int> categoryIds;
  final List<int> manufacturerIds;
  final List<String> tags;
  final bool showOnHomepage;
  final bool markAsNew;
  final int displayOrder;

  /// Null leaves it out: a new product is published; an edit keeps its setting.
  final bool? published;

  /// Null leaves it out: a new product has none; an edit keeps the stored
  /// stock, including what orders took meanwhile. Change stock on its own.
  final int? stockQuantity;
  final ProductCatalogData catalog;
}

class ProductDetail {
  const ProductDetail({
    required this.productId,
    required this.input,
    required this.published,
    required this.stockQuantity,
    required this.updatedAt,
  });

  final int productId;

  /// The editable fields as stored (without stock and published).
  final ProductInput input;
  final bool published;
  final int stockQuantity;
  final DateTime? updatedAt;

  String get name => input.name;
  bool get hasCombinations => input.catalog.hasCombinations;
}
