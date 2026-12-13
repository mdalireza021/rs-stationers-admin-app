/// How an attribute is chosen on the product page. Only [checkboxes] allows
/// several values at once.
const attributeControlTypes = [
  'DropdownList',
  'RadioList',
  'ColorSquares',
  'Checkboxes',
];
const checkboxes = 'Checkboxes';

class AttributeValue {
  const AttributeValue({
    required this.valueId,
    required this.name,
    this.colorRgb,
    this.priceAdjustment = 0,
    this.isPreSelected = false,
    this.pictureId,
    this.displayOrder = 0,
  });

  final int valueId;
  final String name;
  final String? colorRgb;

  /// Added to the price when selected; may be negative.
  final double priceAdjustment;
  final bool isPreSelected;
  final int? pictureId;
  final int displayOrder;
}

class ProductAttribute {
  const ProductAttribute({
    required this.attributeId,
    required this.name,
    this.controlType = 'DropdownList',
    this.isRequired = false,
    this.displayOrder = 0,
    this.values = const [],
  });

  final int attributeId;
  final String name;
  final String controlType;
  final bool isRequired;
  final int displayOrder;
  final List<AttributeValue> values;
}

class AttributeSelection {
  const AttributeSelection(this.attributeId, this.valueId);
  final int attributeId;
  final int valueId;
}

/// A sellable variant: one choice of values with its own stock and price.
class ProductCombination {
  const ProductCombination({
    required this.selections,
    this.sku,
    this.stockQuantity,
    this.overriddenPrice,
    this.overriddenOldPrice,
    this.pictureId,
  });

  final List<AttributeSelection> selections;
  final String? sku;

  /// Null leaves it out: a new variant has none, and an existing one keeps its stock.
  final int? stockQuantity;

  /// Replaces the base price and the adjustments of the values it covers.
  final double? overriddenPrice;
  final double? overriddenOldPrice;
  final int? pictureId;

  /// Identifies the variant by its values, regardless of order.
  String get key =>
      (selections.map((s) => '${s.attributeId}:${s.valueId}').toList()..sort())
          .join('|');
}

/// A picture of a product. Attribute values and variants refer to it by
/// [pictureId], which is unique within the product.
class ProductPicture {
  const ProductPicture({
    required this.pictureId,
    required this.imageUrl,
    this.thumbImageUrl,
    this.fullSizeImageUrl,
    this.title,
    this.alternateText,
    this.displayOrder = 0,
  });

  final int pictureId;
  final String imageUrl;

  /// Fall back to [imageUrl] on the server when null.
  final String? thumbImageUrl;
  final String? fullSizeImageUrl;
  final String? title;
  final String? alternateText;
  final int displayOrder;

  String get previewUrl => thumbImageUrl ?? imageUrl;

  ProductPicture copyWith({
    String? title,
    String? alternateText,
    int? displayOrder,
  }) => ProductPicture(
    pictureId: pictureId,
    imageUrl: imageUrl,
    thumbImageUrl: thumbImageUrl,
    fullSizeImageUrl: fullSizeImageUrl,
    title: title ?? this.title,
    alternateText: alternateText ?? this.alternateText,
    displayOrder: displayOrder ?? this.displayOrder,
  );
}

/// A name and value shown in the product's specification table.
class ProductSpecification {
  const ProductSpecification({
    required this.name,
    required this.value,
    this.displayOrder = 0,
  });
  final String name;
  final String value;
  final int displayOrder;
}

/// Pictures, specifications, attributes and variants of a product.
///
/// The admin API replaces the whole product on save, so all of them are sent
/// every time. Attributes and variants are edited in the variants editor.
class ProductCatalogData {
  const ProductCatalogData({
    this.pictures = const [],
    this.specifications = const [],
    this.attributes = const [],
    this.combinations = const [],
  });

  final List<ProductPicture> pictures;
  final List<ProductSpecification> specifications;
  final List<ProductAttribute> attributes;
  final List<ProductCombination> combinations;

  bool get hasCombinations => combinations.isNotEmpty;

  ProductCatalogData copyWith({
    List<ProductPicture>? pictures,
    List<ProductSpecification>? specifications,
    List<ProductAttribute>? attributes,
    List<ProductCombination>? combinations,
  }) => ProductCatalogData(
    pictures: pictures ?? this.pictures,
    specifications: specifications ?? this.specifications,
    attributes: attributes ?? this.attributes,
    combinations: combinations ?? this.combinations,
  );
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
