import 'package:dio/dio.dart';

import '../../../../core/api/catalog.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/format.dart';
import '../../domain/entities/language.dart';

/// A store holds at most 30 languages; one page of 100 is all of them.
const _pageMax = 100;

Language languageFromJson(Map<String, dynamic> j) => Language(
  languageId: jsonInt(j['languageId'])!,
  name: j['name'] as String,
  nativeName: (j['nativeName'] as String?) ?? (j['name'] as String),
  languageCode: (j['languageCode'] as String?) ?? '',
  locale: (j['locale'] as String?) ?? (j['languageCode'] as String? ?? ''),
  flagImageFileName: j['flagImageFileName'] as String?,
  isRtl: j['isRtl'] as bool? ?? false,
  isActive: j['isActive'] as bool? ?? false,
  isDefault: j['isDefault'] as bool? ?? false,
  displayOrder: jsonInt(j['displayOrder']) ?? 0,
  resourceCount: jsonInt(j['resourceCount']) ?? 0,
  translatedResourceCount: jsonInt(j['translatedResourceCount']) ?? 0,
  missingResourceCount: jsonInt(j['missingResourceCount']) ?? 0,
  translatedPropertyCount: jsonInt(j['translatedPropertyCount']) ?? 0,
  createdAt: parseDate(j['createdAt']),
  updatedAt: parseDate(j['updatedAt']),
);

LanguageResource resourceFromJson(Map<String, dynamic> j) => LanguageResource(
  resourceName: j['resourceName'] as String,
  defaultValue: (j['defaultValue'] as String?) ?? '',
  resourceId: jsonInt(j['resourceId']),
  value: j['value'] as String?,
);

SavedResource savedResourceFromJson(Map<String, dynamic> j) => SavedResource(
  resourceId: jsonInt(j['resourceId'])!,
  languageId: jsonInt(j['languageId'])!,
  resourceName: j['resourceName'] as String,
  resourceValue: (j['resourceValue'] as String?) ?? '',
);

EntityTranslation translationFromJson(Map<String, dynamic> j) =>
    EntityTranslation(
      entityType: j['entityType'] as String,
      entityId: jsonInt(j['entityId'])!,
      languageId: jsonInt(j['languageId'])!,
      properties: jsonList(
        j['properties'],
        (p) => TranslationProperty(
          property: p['property'] as String,
          defaultValue: p['defaultValue'] as String?,
          value: p['value'] as String?,
        ),
      ),
    );

MissingTranslation missingFromJson(Map<String, dynamic> j) =>
    MissingTranslation(
      entityId: jsonInt(j['entityId'])!,
      label: (j['label'] as String?) ?? '',
      defaultValue: j['defaultValue'] as String?,
      property: j['property'] as String,
    );

Map<String, dynamic> _translationQuery(TranslationKey k) => {
  'entityType': k.entity.wire,
  'entityId': k.entityId,
  'languageId': k.languageId,
};

class LanguagesRemoteDataSource {
  LanguagesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<Language>> list() async {
    final data = jsonMap(
      await _dio.get(
        Endpoints.languages,
        queryParameters: {'pageNumber': 1, 'pageSize': _pageMax},
      ),
    );
    return jsonList(data['items'], languageFromJson);
  }

  Future<Language> get(int id) async =>
      languageFromJson(jsonMap(await _dio.get(Endpoints.language(id))));

  Future<Language> create(LanguageDraft draft) async => languageFromJson(
    jsonMap(await _dio.post(Endpoints.languages, data: draft.toCreateJson())),
  );

  Future<Language> update(int id, Map<String, dynamic> changes) async =>
      languageFromJson(
        jsonMap(await _dio.put(Endpoints.language(id), data: changes)),
      );

  Future<Language> setActive(int id, bool isActive) async => languageFromJson(
    jsonMap(
      await _dio.patch(
        Endpoints.languageStatus(id),
        data: {'isActive': isActive},
      ),
    ),
  );

  Future<Language> makeDefault(int id) async =>
      languageFromJson(jsonMap(await _dio.post(Endpoints.languageDefault(id))));

  Future<void> delete(int id, {bool withTranslations = false}) async {
    await _dio.delete(
      Endpoints.language(id),
      queryParameters: {if (withTranslations) 'withTranslations': true},
    );
  }

  Future<Paged<LanguageResource>> resources(
    int languageId, {
    required ResourceStatus status,
    required String search,
    required int page,
    required int pageSize,
  }) async => Paged.fromJson(
    jsonMap(
      await _dio.get(
        Endpoints.languageResources,
        queryParameters: {
          'languageId': languageId,
          'status': status.name,
          if (search.trim().isNotEmpty) 'search': search.trim(),
          'pageNumber': page,
          'pageSize': pageSize,
        },
      ),
    ),
    resourceFromJson,
  );

  Future<SavedResource> addResource(
    int languageId,
    String name,
    String value,
  ) async => savedResourceFromJson(
    jsonMap(
      await _dio.post(
        Endpoints.languageResources,
        data: {
          'languageId': languageId,
          'resourceName': name,
          'resourceValue': value,
        },
      ),
    ),
  );

  Future<SavedResource> updateResource(int resourceId, String value) async =>
      savedResourceFromJson(
        jsonMap(
          await _dio.put(
            Endpoints.languageResource(resourceId),
            data: {'resourceValue': value},
          ),
        ),
      );

  Future<BulkResult> saveResources(
    int languageId,
    Map<String, String> values,
  ) async {
    final data = jsonMap(
      await _dio.put(
        Endpoints.languageBulkResources(languageId),
        data: {
          'items': [
            for (final e in values.entries)
              {'resourceName': e.key, 'resourceValue': e.value},
          ],
        },
      ),
    );
    return BulkResult(
      created: jsonInt(data['created']) ?? 0,
      updated: jsonInt(data['updated']) ?? 0,
    );
  }

  Future<void> deleteResource(int resourceId) async {
    await _dio.delete(Endpoints.languageResource(resourceId));
  }

  Future<EntityTranslation> translation(TranslationKey key) async =>
      translationFromJson(
        jsonMap(
          await _dio.get(
            Endpoints.translations,
            queryParameters: _translationQuery(key),
          ),
        ),
      );

  Future<EntityTranslation> saveTranslation(
    TranslationKey key,
    Map<String, String?> values,
  ) async => translationFromJson(
    jsonMap(
      await _dio.put(
        Endpoints.translations,
        data: {..._translationQuery(key), 'values': values},
      ),
    ),
  );

  Future<Paged<MissingTranslation>> missing(
    MissingQuery q, {
    required int page,
    required int pageSize,
  }) async => Paged.fromJson(
    jsonMap(
      await _dio.get(
        Endpoints.translationsMissing,
        queryParameters: {
          'entityType': q.entity.wire,
          'languageId': q.languageId,
          'property': q.property,
          'pageNumber': page,
          'pageSize': pageSize,
        },
      ),
    ),
    missingFromJson,
  );
}
