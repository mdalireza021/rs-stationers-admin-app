import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/catalog.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/format.dart';
import '../../domain/entities/variant.dart';

VariantValue _value(Map<String, dynamic> j) => VariantValue(
  attributeId: jsonInt(j['attributeId'])!,
  attributeName: j['attributeName'] as String? ?? '',
  optionId: jsonInt(j['optionId'])!,
  value: j['value'] as String? ?? '',
);

Variant variantFromJson(Map<String, dynamic> j) {
  final values = jsonList(j['values'], _value);
  return Variant(
    id: jsonInt(j['variantId']),
    sku: j['sku'] as String,
    barcode: j['barcode'] as String?,
    active: j['status'] != 'INACTIVE',
    isDefault: j['isDefault'] as bool? ?? false,
    position: jsonInt(j['position']),
    weightGrams: jsonInt(j['weightGrams']),
    lengthMm: jsonInt(j['lengthMm']),
    widthMm: jsonInt(j['widthMm']),
    heightMm: jsonInt(j['heightMm']),
    orderMinimum: jsonInt(j['orderMinimumQuantity']),
    orderMaximum: jsonInt(j['orderMaximumQuantity']),
    optionIds: [for (final v in values) v.optionId],
    values: values,
  );
}

/// `PUT` clears what is left out, so everything the form holds is sent.
Map<String, dynamic> variantToJson(Variant v) => {
  'sku': v.sku,
  'barcode': ?v.barcode,
  'status': v.active ? 'ACTIVE' : 'INACTIVE',
  if (v.optionIds.isNotEmpty) 'optionIds': v.optionIds,
  'weightGrams': ?v.weightGrams,
  'lengthMm': ?v.lengthMm,
  'widthMm': ?v.widthMm,
  'heightMm': ?v.heightMm,
  'orderMinimumQuantity': ?v.orderMinimum,
  'orderMaximumQuantity': ?v.orderMaximum,
  'position': ?v.position,
  'isDefault': v.isDefault,
};

Combination combinationFromJson(Map<String, dynamic> j) => Combination(
  optionIds: [for (final o in j['optionIds'] as List) (o as num).toInt()],
  values: jsonList(j['values'], _value),
  sku: j['sku'] as String? ?? '',
  exists: j['exists'] as bool? ?? false,
  skuTaken: j['skuTaken'] as bool? ?? false,
);

Price priceFromJson(Map<String, dynamic> j) => Price(
  regularPrice: j['regularPrice'] as String,
  salePrice: j['salePrice'] as String?,
  costPrice: j['costPrice'] as String?,
  saleStartAt: parseDate(j['saleStartAt']),
  saleEndAt: parseDate(j['saleEndAt']),
  effectivePrice: j['effectivePrice'] as String?,
  onSale: j['onSale'] as bool? ?? false,
);

/// The whole price: `PUT` replaces it, cost price included.
Map<String, dynamic> priceToJson(Price p) => {
  'regularPrice': p.regularPrice,
  'salePrice': ?p.salePrice,
  'costPrice': ?p.costPrice,
  // The sale dates mean nothing without a sale price, and are refused.
  if (p.salePrice != null) ...{
    'saleStartAt': ?p.saleStartAt?.toUtc().toIso8601String(),
    'saleEndAt': ?p.saleEndAt?.toUtc().toIso8601String(),
  },
};

class VariantsRemoteDataSource {
  VariantsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<Variant>> list(int p) async => jsonList(
    unwrap(await _dio.get(Endpoints.catalogVariants(p))),
    variantFromJson,
  );

  Future<Variant> get(int p, int v) async =>
      variantFromJson(jsonMap(await _dio.get(Endpoints.catalogVariant(p, v))));

  Future<Variant> save(int p, Variant v) async {
    final body = variantToJson(v);
    final res = v.id == null
        ? await _dio.post(Endpoints.catalogVariants(p), data: body)
        : await _dio.put(Endpoints.catalogVariant(p, v.id!), data: body);
    return variantFromJson(jsonMap(res));
  }

  Future<void> delete(int p, int v) async =>
      unwrap(await _dio.delete(Endpoints.catalogVariant(p, v)));

  String _axes(int p) => '${Endpoints.catalogProduct(p)}/variant-axes';

  List<VariantAxis> _axisList(Response<dynamic> r) => jsonList(
    unwrap(r),
    (j) => VariantAxis(
      attributeId: jsonInt(j['attributeId'])!,
      name: j['name'] as String? ?? '',
    ),
  );

  Future<List<VariantAxis>> axes(int p) async =>
      _axisList(await _dio.get(_axes(p)));

  Future<List<VariantAxis>> saveAxes(int p, List<VariantAxis> axes) async =>
      _axisList(
        await _dio.put(
          _axes(p),
          data: {
            'axes': [
              for (final a in axes)
                {
                  'attributeId': a.attributeId,
                  'existingVariantsOptionId': ?a.existingVariantsOptionId,
                },
            ],
          },
        ),
      );

  Future<List<Combination>> preview(
    int p,
    Map<int, List<int>> axes,
    String? skuPrefix,
  ) async {
    final data = jsonMap(
      await _dio.post(
        '${Endpoints.catalogVariants(p)}/preview',
        data: {
          'axes': [
            for (final e in axes.entries)
              {'attributeId': e.key, 'optionIds': e.value},
          ],
          'skuPrefix': ?skuPrefix,
        },
      ),
    );
    return jsonList(data['combinations'], combinationFromJson);
  }

  Future<int> generate(
    int p,
    List<int> axisIds,
    List<NewVariant> variants,
    bool active,
  ) async {
    final data = jsonMap(
      await _dio.post(
        '${Endpoints.catalogVariants(p)}/generate',
        data: {
          'axes': axisIds,
          'variants': [
            for (final v in variants)
              {
                'optionIds': v.optionIds,
                'sku': v.sku,
                'status': active ? 'ACTIVE' : 'INACTIVE',
              },
          ],
        },
      ),
    );
    return (data['created'] as List? ?? const []).length;
  }

  String _prices(int p) => '${Endpoints.catalogProduct(p)}/prices';
  String _price(int p, int v) => '${Endpoints.catalogVariant(p, v)}/price';

  Future<List<VariantPrice>> prices(int p) async => jsonList(
    unwrap(await _dio.get(_prices(p))),
    (j) => VariantPrice(
      variantId: jsonInt(j['variantId'])!,
      sku: j['sku'] as String,
      price: j['price'] == null
          ? null
          : priceFromJson(j['price'] as Map<String, dynamic>),
    ),
  );

  Future<void> savePrices(int p, Map<int, Price> prices) async => unwrap(
    await _dio.put(
      _prices(p),
      data: {
        'prices': [
          for (final e in prices.entries)
            {'variantId': e.key, ...priceToJson(e.value)},
        ],
      },
    ),
  );

  Future<void> savePrice(int p, int v, Price price) async =>
      unwrap(await _dio.put(_price(p, v), data: priceToJson(price)));

  Future<void> deletePrice(int p, int v) async =>
      unwrap(await _dio.delete(_price(p, v)));
}
