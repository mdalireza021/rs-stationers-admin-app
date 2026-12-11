import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/catalog.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/catalog_product.dart';

CatalogProductSummary productSummaryFromJson(Map<String, dynamic> j) =>
    CatalogProductSummary(
      id: jsonInt(j['productId'])!,
      name: j['name'] as String,
      status: ProductStatus.fromCode(j['status'] as String?),
      type: ProductType.fromCode(j['productType'] as String?),
      brandName: (j['brand'] as Map?)?['name'] as String?,
      categoryName: (j['primaryCategory'] as Map?)?['name'] as String?,
      imageUrl: j['imageUrl'] as String?,
      variantCount: jsonInt(j['variantCount']) ?? 0,
      minPrice: j['minPrice'] as String?,
      maxPrice: j['maxPrice'] as String?,
      availableQty: jsonInt(j['availableQty']) ?? 0,
    );

CatalogProduct productFromJson(Map<String, dynamic> j) {
  final categories = (j['categories'] as List? ?? const [])
      .cast<Map<String, dynamic>>();
  return CatalogProduct(
    id: jsonInt(j['productId']),
    name: j['name'] as String,
    slug: j['slug'] as String?,
    status: ProductStatus.fromCode(j['status'] as String?),
    type: ProductType.fromCode(j['productType'] as String?),
    brandId: jsonInt((j['brand'] as Map?)?['brandId']),
    categoryIds: [
      for (final c in categories)
        if (c['isPrimary'] == true) jsonInt(c['categoryId'])!,
      for (final c in categories)
        if (c['isPrimary'] != true) jsonInt(c['categoryId'])!,
    ],
    description: j['description'] as String?,
    shortDescription: j['shortDescription'] as String?,
    isFreeShipping: j['isFreeShipping'] as bool? ?? false,
    deliveryEstimate: j['deliveryEstimate'] as String?,
    showOnHomepage: j['showOnHomepage'] as bool? ?? false,
    markAsNew: j['markAsNew'] as bool? ?? false,
    displayOrder: jsonInt(j['displayOrder']) ?? 0,
    tags: [for (final t in j['tags'] as List? ?? const []) t as String],
    metaTitle: j['metaTitle'] as String?,
    metaDescription: j['metaDescription'] as String?,
    metaKeywords: j['metaKeywords'] as String?,
  );
}

/// The whole product: `PUT` clears whatever is left out.
Map<String, dynamic> productToJson(CatalogProduct p) => {
  'name': p.name,
  'slug': ?p.slug,
  'productType': p.type.code,
  'brandId': ?p.brandId,
  'categoryIds': p.categoryIds,
  'description': ?p.description,
  'shortDescription': ?p.shortDescription,
  'isFreeShipping': p.isFreeShipping,
  'deliveryEstimate': ?p.deliveryEstimate,
  'showOnHomepage': p.showOnHomepage,
  'markAsNew': p.markAsNew,
  'displayOrder': p.displayOrder,
  'tags': p.tags,
  'metaTitle': ?p.metaTitle,
  'metaDescription': ?p.metaDescription,
  'metaKeywords': ?p.metaKeywords,
};

Map<String, dynamic> firstVariantToJson(FirstVariant v) => {
  'sku': v.sku,
  'barcode': ?v.barcode,
  if (v.regularPrice != null)
    'price': {'regularPrice': v.regularPrice, 'salePrice': ?v.salePrice},
};

Specification specificationFromJson(Map<String, dynamic> j) => Specification(
  attributeId: jsonInt(j['attributeId'])!,
  textValue: j['textValue'] as String?,
  numberValue: j['numberValue'] as num?,
  booleanValue: j['booleanValue'] as bool?,
  optionIds: [
    for (final o in j['options'] as List? ?? const [])
      jsonInt((o as Map)['optionId'])!,
  ],
);

Map<String, dynamic> specificationToJson(Specification s) => {
  'attributeId': s.attributeId,
  'textValue': ?s.textValue,
  'numberValue': ?s.numberValue,
  'booleanValue': ?s.booleanValue,
  if (s.optionIds.isNotEmpty) 'optionIds': s.optionIds,
};

CatalogImage catalogImageFromJson(Map<String, dynamic> j) => CatalogImage(
  id: jsonInt(j['imageId']),
  url: j['url'] as String,
  thumbUrl: j['thumbUrl'] as String?,
  fullSizeUrl: j['fullSizeUrl'] as String?,
  altText: j['altText'] as String?,
  title: j['title'] as String?,
  isPrimary: j['isPrimary'] as bool? ?? false,
  displayOrder: jsonInt(j['displayOrder']) ?? 0,
);

Map<String, dynamic> catalogImageToJson(CatalogImage i) => {
  'url': i.url,
  'thumbUrl': ?i.thumbUrl,
  'fullSizeUrl': ?i.fullSizeUrl,
  'altText': ?i.altText,
  'title': ?i.title,
  'isPrimary': i.isPrimary,
  'displayOrder': i.displayOrder,
};

class CatalogProductsRemoteDataSource {
  CatalogProductsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<CatalogProductSummary>> list(ListParams p) async => catalogPage(
    unwrap(
      await _dio.get(
        Endpoints.catalogProducts,
        queryParameters: catalogQuery(p),
      ),
    ),
    p,
    productSummaryFromJson,
  );

  Future<CatalogProduct> get(int id) async =>
      productFromJson(jsonMap(await _dio.get(Endpoints.catalogProduct(id))));

  Future<CatalogProduct> create(CatalogProduct p, FirstVariant? v) async =>
      productFromJson(
        jsonMap(
          await _dio.post(
            Endpoints.catalogProducts,
            data: {
              ...productToJson(p),
              if (v != null) 'variant': firstVariantToJson(v),
            },
          ),
        ),
      );

  Future<CatalogProduct> update(CatalogProduct p) async => productFromJson(
    jsonMap(
      await _dio.put(Endpoints.catalogProduct(p.id!), data: productToJson(p)),
    ),
  );

  Future<CatalogProduct> setStatus(int id, ProductStatus status) async =>
      productFromJson(
        jsonMap(
          await _dio.patch(
            '${Endpoints.catalogProduct(id)}/status',
            data: {'status': status.code},
          ),
        ),
      );

  Future<void> delete(int id) async =>
      unwrap(await _dio.delete(Endpoints.catalogProduct(id)));

  String _specs(int id) => '${Endpoints.catalogProduct(id)}/specifications';

  Future<List<Specification>> specifications(int id) async =>
      jsonList(unwrap(await _dio.get(_specs(id))), specificationFromJson);

  Future<List<Specification>> saveSpecifications(
    int id,
    List<Specification> specs,
  ) async => jsonList(
    unwrap(
      await _dio.put(
        _specs(id),
        data: {
          'specifications': [for (final s in specs) specificationToJson(s)],
        },
      ),
    ),
    specificationFromJson,
  );

  String _images(ImageOwner o) => o.variantId == null
      ? '${Endpoints.catalogProduct(o.productId)}/images'
      : '${Endpoints.catalogVariant(o.productId, o.variantId!)}/images';

  List<CatalogImage> _imageList(Response<dynamic> r) =>
      jsonList(unwrap(r), catalogImageFromJson);

  Future<List<CatalogImage>> images(ImageOwner o) async =>
      _imageList(await _dio.get(_images(o)));

  Future<List<CatalogImage>> saveImage(ImageOwner o, CatalogImage i) async =>
      _imageList(
        i.id == null
            ? await _dio.post(_images(o), data: catalogImageToJson(i))
            : await _dio.put(
                '${_images(o)}/${i.id}',
                data: catalogImageToJson(i),
              ),
      );

  Future<List<CatalogImage>> deleteImage(ImageOwner o, int id) async =>
      _imageList(await _dio.delete('${_images(o)}/$id'));
}
