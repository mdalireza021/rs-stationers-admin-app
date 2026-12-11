enum AttributeInputType {
  text('TEXT', 'Text'),
  number('NUMBER', 'Number'),
  boolean('BOOLEAN', 'Yes / no'),
  select('SELECT', 'One option'),
  multiSelect('MULTI_SELECT', 'Several options');

  const AttributeInputType(this.code, this.label);
  final String code, label;

  bool get hasOptions => this == select || this == multiSelect;

  static AttributeInputType fromCode(String? code) =>
      values.firstWhere((t) => t.code == code, orElse: () => text);
}

enum AttributeScope {
  specification('PRODUCT_SPECIFICATION', 'Product specification'),
  variantOption('VARIANT_OPTION', 'Variant option');

  const AttributeScope(this.code, this.label);
  final String code, label;

  static AttributeScope fromCode(String? code) =>
      code == variantOption.code ? variantOption : specification;
}

class AttributeOption {
  const AttributeOption({
    this.id,
    required this.value,
    this.swatchHex,
    this.displayOrder,
  });

  /// Null before it is saved.
  final int? id;
  final String value;
  final String? swatchHex;

  /// Null on a new option puts it last.
  final int? displayOrder;
}

class Attribute {
  const Attribute({
    this.id,
    required this.key,
    required this.name,
    required this.inputType,
    required this.scope,
    this.unit,
    this.options = const [],
  });

  final int? id;
  final String key, name;
  final AttributeInputType inputType;
  final AttributeScope scope;
  final String? unit;
  final List<AttributeOption> options;
}

/// An attribute as a category offers it, its own or its parent's.
class CategoryAttribute {
  const CategoryAttribute({
    required this.attribute,
    required this.isRequired,
    required this.isFilterable,
    required this.displayOrder,
    required this.inherited,
    required this.sourceCategoryId,
  });

  final Attribute attribute;
  final bool isRequired, isFilterable, inherited;
  final int displayOrder;
  final int? sourceCategoryId;
}
