enum ProductStatus {
  draft('DRAFT', 'Draft'),
  active('ACTIVE', 'Active'),
  archived('ARCHIVED', 'Archived');

  const ProductStatus(this.code, this.label);
  final String code, label;

  static ProductStatus fromCode(String? code) =>
      values.firstWhere((s) => s.code == code, orElse: () => draft);
}

enum ProductType {
  simple('SIMPLE', 'Simple'),
  variable('VARIABLE', 'With variants');

  const ProductType(this.code, this.label);
  final String code, label;

  static ProductType fromCode(String? code) =>
      code == variable.code ? variable : simple;
}

/// A row of the product list.
class CatalogProductSummary {
  const CatalogProductSummary({
    required this.id,
    required this.name,
    required this.status,
    required this.type,
    this.brandName,
    this.categoryName,
    this.imageUrl,
    required this.variantCount,
    this.minPrice,
    this.maxPrice,
    required this.availableQty,
  });

  final int id;
  final String name;
  final ProductStatus status;
  final ProductType type;
  final String? brandName, categoryName, imageUrl;
  final int variantCount, availableQty;

  /// Money is text, as the API sends it.
  final String? minPrice, maxPrice;
}

class CatalogProduct {
  const CatalogProduct({
    this.id,
    required this.name,
    this.slug,
    this.status = ProductStatus.draft,
    this.type = ProductType.simple,
    this.brandId,
    this.categoryIds = const [],
    this.description,
    this.shortDescription,
    this.isFreeShipping = false,
    this.deliveryEstimate,
    this.showOnHomepage = false,
    this.markAsNew = false,
    this.displayOrder = 0,
    this.tags = const [],
    this.metaTitle,
    this.metaDescription,
    this.metaKeywords,
  });

  final int? id;
  final String name;
  final String? slug;
  final ProductStatus status;
  final ProductType type;
  final int? brandId;

  /// The first is the primary category.
  final List<int> categoryIds;
  final String? description, shortDescription, deliveryEstimate;
  final bool isFreeShipping, showOnHomepage, markAsNew;
  final int displayOrder;
  final List<String> tags;
  final String? metaTitle, metaDescription, metaKeywords;
}

/// The one variant created together with a simple product.
class FirstVariant {
  const FirstVariant({
    required this.sku,
    this.barcode,
    this.regularPrice,
    this.salePrice,
  });

  final String sku;
  final String? barcode, regularPrice, salePrice;
}

class Specification {
  const Specification({
    required this.attributeId,
    this.textValue,
    this.numberValue,
    this.booleanValue,
    this.optionIds = const [],
  });

  final int attributeId;
  final String? textValue;
  final num? numberValue;
  final bool? booleanValue;
  final List<int> optionIds;
}

/// A picture of a product, or of one of its variants when [variantId] is set.
typedef ImageOwner = ({int productId, int? variantId});

class CatalogImage {
  const CatalogImage({
    this.id,
    required this.url,
    this.thumbUrl,
    this.fullSizeUrl,
    this.altText,
    this.title,
    this.isPrimary = false,
    this.displayOrder = 0,
  });

  final int? id;
  final String url;
  final String? thumbUrl, fullSizeUrl, altText, title;
  final bool isPrimary;
  final int displayOrder;
}
