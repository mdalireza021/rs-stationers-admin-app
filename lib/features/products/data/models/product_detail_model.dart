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
      pictures: _maps(j['pictures']),
      specifications: _maps(j['specifications']),
      attributes: _maps(j['attributes']),
      combinations: _maps(j['combinations']),
    ),
  ),
);

/// A field the server returned as 0 where it means "none" (a picture id or a
/// price override): sending 0 back would be refused, so it becomes null.
dynamic _zeroToNull(dynamic v) => v is num && v == 0 ? null : v;

Map<String, dynamic> _cleanAttribute(Map<String, dynamic> a) => {
  ...a,
  'values': [
    for (final v in _maps(a['values']))
      {...v, 'pictureId': _zeroToNull(v['pictureId'])},
  ],
};

Map<String, dynamic> _cleanCombination(Map<String, dynamic> c) {
  final out = {...c}..remove('attributesKey'); // read-only
  for (final k in ['overriddenPrice', 'overriddenOldPrice', 'pictureId']) {
    if (out.containsKey(k)) out[k] = _zeroToNull(out[k]);
  }
  return out;
}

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
  'pictures': p.catalog.pictures,
  'specifications': p.catalog.specifications,
  'attributes': p.catalog.attributes.map(_cleanAttribute).toList(),
  'combinations': p.catalog.combinations.map(_cleanCombination).toList(),
};
