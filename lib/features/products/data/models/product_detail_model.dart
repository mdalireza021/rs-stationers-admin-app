import '../../../../core/format.dart';
import '../../domain/entities/product_detail.dart';

List<Map<String, dynamic>> _maps(dynamic v) =>
    (v as List? ?? const []).cast<Map<String, dynamic>>();

List<int> _ints(dynamic v) =>
    (v as List? ?? const []).map((e) => (e as num).toInt()).toList();

double? _num(dynamic v) => (v as num?)?.toDouble();

ProductDetail productDetailFromJson(Map<String, dynamic> j) => ProductDetail(
  productId: (j['productId'] as num).toInt(),
  published: (j['published'] as bool?) ?? false,
  stockQuantity: (j['stockQuantity'] as num?)?.toInt() ?? 0,
  updatedAt: parseDate(j['updatedAt']),
  input: ProductInput(
    name: j['name'] as String,
    seName: j['seName'] as String?,
    shortDescription: j['shortDescription'] as String?,
    fullDescription: j['fullDescription'] as String?,
    sku: j['sku'] as String?,
    price: _num(j['price']) ?? 0,
    oldPrice: _num(j['oldPrice']),
    orderMinimumQuantity: (j['orderMinimumQuantity'] as num?)?.toInt() ?? 1,
    orderMaximumQuantity: (j['orderMaximumQuantity'] as num?)?.toInt() ?? 10000,
    disableBuyButton: (j['disableBuyButton'] as bool?) ?? false,
    isFreeShipping: (j['isFreeShipping'] as bool?) ?? false,
    deliveryDate: j['deliveryDate'] as String?,
    categoryIds: _ints(j['categoryIds']),
    manufacturerIds: _ints(j['manufacturerIds']),
    tags: (j['tags'] as List? ?? const []).cast<String>(),
    showOnHomepage: (j['showOnHomepage'] as bool?) ?? false,
    markAsNew: (j['markAsNew'] as bool?) ?? false,
    displayOrder: (j['displayOrder'] as num?)?.toInt() ?? 0,
    catalog: ProductCatalogData(
      pictures: [for (final p in _maps(j['pictures'])) _picture(p)],
      specifications: [
        for (final sp in _maps(j['specifications']))
          ProductSpecification(
            name: sp['name'] as String? ?? '',
            value: sp['value'] as String? ?? '',
            displayOrder: (sp['displayOrder'] as num?)?.toInt() ?? 0,
          ),
      ],
      attributes: [for (final a in _maps(j['attributes'])) _attribute(a)],
      combinations: [for (final c in _maps(j['combinations'])) _combination(c)],
    ),
  ),
);

/// The server shows 0 where it means "none" (a picture id or a price
/// override); sending 0 back would be refused, so it reads as null.
int? _id(dynamic v) {
  final n = (v as num?)?.toInt();
  return n == null || n == 0 ? null : n;
}

double? _price(dynamic v) {
  final n = (v as num?)?.toDouble();
  return n == null || n == 0 ? null : n;
}

ProductPicture _picture(Map<String, dynamic> p) => ProductPicture(
  pictureId: (p['pictureId'] as num).toInt(),
  imageUrl: p['imageUrl'] as String,
  thumbImageUrl: p['thumbImageUrl'] as String?,
  fullSizeImageUrl: p['fullSizeImageUrl'] as String?,
  title: p['title'] as String?,
  alternateText: p['alternateText'] as String?,
  displayOrder: (p['displayOrder'] as num?)?.toInt() ?? 0,
);

ProductAttribute _attribute(Map<String, dynamic> a) => ProductAttribute(
  attributeId: (a['attributeId'] as num).toInt(),
  name: a['name'] as String,
  controlType: (a['controlType'] as String?) ?? 'DropdownList',
  isRequired: (a['isRequired'] as bool?) ?? false,
  displayOrder: (a['displayOrder'] as num?)?.toInt() ?? 0,
  values: [
    for (final v in _maps(a['values']))
      AttributeValue(
        valueId: (v['valueId'] as num).toInt(),
        name: v['name'] as String,
        colorRgb: v['colorRgb'] as String?,
        priceAdjustment: _num(v['priceAdjustment']) ?? 0,
        isPreSelected: (v['isPreSelected'] as bool?) ?? false,
        pictureId: _id(v['pictureId']),
        displayOrder: (v['displayOrder'] as num?)?.toInt() ?? 0,
      ),
  ],
);

ProductCombination _combination(Map<String, dynamic> c) => ProductCombination(
  selections: [
    for (final s in _maps(c['attributes']))
      AttributeSelection(
        (s['attributeId'] as num).toInt(),
        (s['valueId'] as num).toInt(),
      ),
  ],
  sku: c['sku'] as String?,
  stockQuantity: (c['stockQuantity'] as num?)?.toInt(),
  overriddenPrice: _price(c['overriddenPrice']),
  overriddenOldPrice: _price(c['overriddenOldPrice']),
  pictureId: _id(c['pictureId']),
);

Map<String, dynamic> _attributeJson(ProductAttribute a) => {
  'attributeId': a.attributeId,
  'name': a.name,
  'controlType': a.controlType,
  'isRequired': a.isRequired,
  'displayOrder': a.displayOrder,
  'values': [
    for (final v in a.values)
      {
        'valueId': v.valueId,
        'name': v.name,
        'colorRgb': v.colorRgb,
        'priceAdjustment': v.priceAdjustment,
        'isPreSelected': v.isPreSelected,
        'pictureId': v.pictureId,
        'displayOrder': v.displayOrder,
      },
  ],
};

Map<String, dynamic> _combinationJson(ProductCombination c) => {
  'attributes': [
    for (final s in c.selections)
      {'attributeId': s.attributeId, 'valueId': s.valueId},
  ],
  'sku': c.sku,
  if (c.stockQuantity != null) 'stockQuantity': c.stockQuantity,
  'overriddenPrice': c.overriddenPrice,
  'overriddenOldPrice': c.overriddenOldPrice,
  'pictureId': c.pictureId,
};

/// The request body for create and replace.
Map<String, dynamic> productInputToJson(ProductInput p) => {
  'name': p.name,
  'seName': p.seName,
  if (p.published != null) 'published': p.published,
  'shortDescription': p.shortDescription,
  'fullDescription': p.fullDescription,
  'sku': p.sku,
  'price': p.price,
  'oldPrice': p.oldPrice,
  if (p.stockQuantity != null) 'stockQuantity': p.stockQuantity,
  'orderMinimumQuantity': p.orderMinimumQuantity,
  'orderMaximumQuantity': p.orderMaximumQuantity,
  'disableBuyButton': p.disableBuyButton,
  'isFreeShipping': p.isFreeShipping,
  'deliveryDate': p.deliveryDate,
  'categoryIds': p.categoryIds,
  'manufacturerIds': p.manufacturerIds,
  'tags': p.tags,
  'showOnHomepage': p.showOnHomepage,
  'markAsNew': p.markAsNew,
  'displayOrder': p.displayOrder,
  'pictures': [
    for (final pic in p.catalog.pictures)
      {
        'pictureId': pic.pictureId,
        'imageUrl': pic.imageUrl,
        'thumbImageUrl': pic.thumbImageUrl,
        'fullSizeImageUrl': pic.fullSizeImageUrl,
        'title': pic.title,
        'alternateText': pic.alternateText,
        'displayOrder': pic.displayOrder,
      },
  ],
  'specifications': [
    for (final sp in p.catalog.specifications)
      {'name': sp.name, 'value': sp.value, 'displayOrder': sp.displayOrder},
  ],
  'attributes': p.catalog.attributes.map(_attributeJson).toList(),
  'combinations': p.catalog.combinations.map(_combinationJson).toList(),
};
