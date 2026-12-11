import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/catalog.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/attribute.dart';

AttributeOption _option(Map<String, dynamic> j) => AttributeOption(
  id: jsonInt(j['optionId']),
  value: j['value'] as String,
  swatchHex: j['swatchHex'] as String?,
  displayOrder: jsonInt(j['displayOrder']),
);

Attribute attributeFromJson(Map<String, dynamic> j) => Attribute(
  id: jsonInt(j['attributeId']),
  key: j['key'] as String,
  name: j['name'] as String,
  inputType: AttributeInputType.fromCode(j['inputType'] as String?),
  scope: AttributeScope.fromCode(j['scope'] as String?),
  unit: j['unit'] as String?,
  options: jsonList(j['options'], _option),
);

CategoryAttribute categoryAttributeFromJson(Map<String, dynamic> j) =>
    CategoryAttribute(
      attribute: attributeFromJson(j),
      isRequired: j['isRequired'] as bool? ?? false,
      isFilterable: j['isFilterable'] as bool? ?? false,
      displayOrder: jsonInt(j['displayOrder']) ?? 0,
      inherited: j['inherited'] as bool? ?? false,
      sourceCategoryId: jsonInt(j['sourceCategoryId']),
    );

Map<String, dynamic> attributeOptionToJson(AttributeOption o) => {
  'value': o.value,
  'swatchHex': ?o.swatchHex,
  'displayOrder': ?o.displayOrder,
};

class AttributesRemoteDataSource {
  AttributesRemoteDataSource(this._dio);
  final Dio _dio;

  String _one(int id) => '${Endpoints.catalogAttributes}/$id';
  String _forCategory(int id) =>
      '${Endpoints.catalogCategories}/$id/attributes';

  Future<Paged<Attribute>> list(ListParams p) async => catalogPage(
    unwrap(
      await _dio.get(
        Endpoints.catalogAttributes,
        queryParameters: catalogQuery(p),
      ),
    ),
    p,
    attributeFromJson,
  );

  Future<Attribute> get(int id) async =>
      attributeFromJson(jsonMap(await _dio.get(_one(id))));

  Future<Attribute> save(Attribute a) async {
    final res = a.id == null
        ? await _dio.post(
            Endpoints.catalogAttributes,
            data: {
              'key': a.key,
              'name': a.name,
              'inputType': a.inputType.code,
              'scope': a.scope.code,
              'unit': ?a.unit,
              if (a.inputType.hasOptions)
                'options': [
                  for (final o in a.options) attributeOptionToJson(o),
                ],
            },
          )
        : await _dio.put(_one(a.id!), data: {'name': a.name, 'unit': ?a.unit});
    return attributeFromJson(jsonMap(res));
  }

  Future<void> delete(int id) async => unwrap(await _dio.delete(_one(id)));

  Future<Attribute> saveOption(int attributeId, AttributeOption o) async {
    final path = '${_one(attributeId)}/options';
    final body = attributeOptionToJson(o);
    final res = o.id == null
        ? await _dio.post(path, data: body)
        : await _dio.put('$path/${o.id}', data: body);
    return attributeFromJson(jsonMap(res));
  }

  Future<Attribute> deleteOption(int attributeId, int optionId) async =>
      attributeFromJson(
        jsonMap(await _dio.delete('${_one(attributeId)}/options/$optionId')),
      );

  List<CategoryAttribute> _list(Response<dynamic> r) =>
      jsonList(unwrap(r), categoryAttributeFromJson);

  Future<List<CategoryAttribute>> forCategory(int categoryId) async =>
      _list(await _dio.get(_forCategory(categoryId)));

  Future<List<CategoryAttribute>> assign(
    int categoryId,
    int attributeId, {
    required bool isRequired,
    required bool isFilterable,
    required int displayOrder,
  }) async => _list(
    await _dio.put(
      '${_forCategory(categoryId)}/$attributeId',
      data: {
        'isRequired': isRequired,
        'isFilterable': isFilterable,
        'displayOrder': displayOrder,
      },
    ),
  );

  Future<List<CategoryAttribute>> unassign(
    int categoryId,
    int attributeId,
  ) async =>
      _list(await _dio.delete('${_forCategory(categoryId)}/$attributeId'));
}
