import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/catalog.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/catalog_group.dart';

CatalogGroup catalogGroupFromJson(Map<String, dynamic> j) => CatalogGroup(
  id: jsonInt(j['categoryId'] ?? j['brandId']),
  name: j['name'] as String,
  slug: j['slug'] as String?,
  description: j['description'] as String?,
  imageUrl: j['imageUrl'] as String?,
  active: j['status'] != 'INACTIVE',
  displayOrder: jsonInt(j['displayOrder']) ?? 0,
  metaTitle: j['metaTitle'] as String?,
  metaDescription: j['metaDescription'] as String?,
  metaKeywords: j['metaKeywords'] as String?,
  parentId: jsonInt(j['parentId']),
  showOnHomepage: j['showOnHomepage'] as bool? ?? false,
  includeInTopMenu: j['includeInTopMenu'] as bool? ?? false,
);

/// The body of a create or replace. `PUT` clears whatever is left out.
Map<String, dynamic> catalogGroupToJson(GroupKind kind, CatalogGroup g) => {
  'name': g.name,
  'slug': ?g.slug,
  'description': ?g.description,
  'imageUrl': ?g.imageUrl,
  'status': g.active ? 'ACTIVE' : 'INACTIVE',
  'displayOrder': g.displayOrder,
  'metaTitle': ?g.metaTitle,
  'metaDescription': ?g.metaDescription,
  'metaKeywords': ?g.metaKeywords,
  if (kind == GroupKind.category) ...{
    'parentId': ?g.parentId,
    'showOnHomepage': g.showOnHomepage,
    'includeInTopMenu': g.includeInTopMenu,
  },
};

class CatalogGroupsRemoteDataSource {
  CatalogGroupsRemoteDataSource(this._dio);
  final Dio _dio;

  String _path(GroupKind kind) => kind == GroupKind.brand
      ? Endpoints.catalogBrands
      : Endpoints.catalogCategories;

  Future<Paged<CatalogGroup>> list(GroupKind kind, ListParams p) async =>
      catalogPage(
        unwrap(await _dio.get(_path(kind), queryParameters: catalogQuery(p))),
        p,
        catalogGroupFromJson,
      );

  Future<List<CatalogGroup>> all(GroupKind kind) =>
      fetchAllPages(_dio, _path(kind), catalogGroupFromJson);

  Future<CatalogGroup> get(GroupKind kind, int id) async =>
      catalogGroupFromJson(jsonMap(await _dio.get('${_path(kind)}/$id')));

  Future<CatalogGroup> save(GroupKind kind, CatalogGroup g) async {
    final body = catalogGroupToJson(kind, g);
    final res = g.id == null
        ? await _dio.post(_path(kind), data: body)
        : await _dio.put('${_path(kind)}/${g.id}', data: body);
    return catalogGroupFromJson(jsonMap(res));
  }

  Future<CatalogGroup> setActive(GroupKind kind, int id, bool active) async =>
      catalogGroupFromJson(
        jsonMap(
          await _dio.patch(
            '${_path(kind)}/$id/status',
            data: {'status': active ? 'ACTIVE' : 'INACTIVE'},
          ),
        ),
      );

  Future<void> delete(GroupKind kind, int id) async =>
      unwrap(await _dio.delete('${_path(kind)}/$id'));
}
