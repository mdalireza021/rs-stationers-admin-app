/// What one variant has on one axis.
class VariantValue {
  const VariantValue({
    required this.attributeId,
    required this.attributeName,
    required this.optionId,
    required this.value,
  });

  final int attributeId, optionId;
  final String attributeName, value;
}

class Variant {
  const Variant({
    this.id,
    required this.sku,
    this.barcode,
    this.active = true,
    this.isDefault = false,
    this.position,
    this.weightGrams,
    this.lengthMm,
    this.widthMm,
    this.heightMm,
    this.orderMinimum,
    this.orderMaximum,
    this.optionIds = const [],
    this.values = const [],
  });

  final int? id;
  final String sku;
  final String? barcode;
  final bool active, isDefault;
  final int? position, weightGrams, lengthMm, widthMm, heightMm;
  final int? orderMinimum, orderMaximum;

  /// One per axis; what is sent.
  final List<int> optionIds;

  /// What the server says they are.
  final List<VariantValue> values;

  /// "Black / M", or the SKU of a product without axes.
  String get title =>
      values.isEmpty ? sku : values.map((v) => v.value).join(' / ');
}

class VariantAxis {
  const VariantAxis({
    required this.attributeId,
    required this.name,
    this.existingVariantsOptionId,
  });

  final int attributeId;
  final String name;

  /// Required for a new axis while there are variants: what they all get.
  final int? existingVariantsOptionId;
}

/// A suggested or existing combination of the generator.
class Combination {
  const Combination({
    required this.optionIds,
    required this.values,
    required this.sku,
    required this.exists,
    required this.skuTaken,
  });

  final List<int> optionIds;
  final List<VariantValue> values;
  final String sku;
  final bool exists, skuTaken;

  String get title => values.map((v) => v.value).join(' / ');
}

class NewVariant {
  const NewVariant({required this.optionIds, required this.sku});
  final List<int> optionIds;
  final String sku;
}

/// Amounts are text, as the API takes and sends them.
class Price {
  const Price({
    required this.regularPrice,
    this.salePrice,
    this.costPrice,
    this.saleStartAt,
    this.saleEndAt,
    this.effectivePrice,
    this.onSale = false,
  });

  final String regularPrice;
  final String? salePrice, costPrice, effectivePrice;
  final DateTime? saleStartAt, saleEndAt;
  final bool onSale;
}

class VariantPrice {
  const VariantPrice({required this.variantId, required this.sku, this.price});
  final int variantId;
  final String sku;
  final Price? price;
}
