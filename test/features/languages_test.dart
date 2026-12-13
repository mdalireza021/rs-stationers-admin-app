import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/languages/data/datasources/languages_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/languages/domain/entities/language.dart';
import 'package:rs_sta_admin_app/features/languages/domain/repositories/languages_repository.dart';
import 'package:rs_sta_admin_app/features/languages/presentation/providers/languages_providers.dart';
import 'package:rs_sta_admin_app/features/languages/presentation/screens/entity_translation_screen.dart';
import 'package:rs_sta_admin_app/features/languages/presentation/screens/language_form_screen.dart';
import 'package:rs_sta_admin_app/features/languages/presentation/screens/languages_screen.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer);
  final Object? Function(RequestOptions o) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final json = {'success': true, 'message': 'ok', 'data': answer(options)};
    return ResponseBody.fromBytes(
      utf8.encode(jsonEncode(json)),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _langJson({
  int id = 3,
  String name = 'Bengali',
  String code = 'bn',
  bool active = false,
  bool isDefault = false,
  int missing = 4,
}) => {
  'languageId': id,
  'name': name,
  'nativeName': 'বাংলা',
  'languageCode': code,
  'locale': 'bn-BD',
  'flagImageFileName': 'bn.png',
  'isRtl': false,
  'isActive': active,
  'isDefault': isDefault,
  'displayOrder': 0,
  'resourceCount': 2,
  'translatedResourceCount': 2,
  'missingResourceCount': missing,
  'translatedPropertyCount': 0,
  'createdAt': '2026-12-13T08:14:03.404Z',
  'updatedAt': '2026-12-13T08:14:03.404Z',
};

Language _lang({
  int id = 3,
  String name = 'Bengali',
  bool active = false,
  bool isDefault = false,
  int missing = 4,
}) => languageFromJson(
  _langJson(
    id: id,
    name: name,
    active: active,
    isDefault: isDefault,
    missing: missing,
  ),
);

Map<String, dynamic> _translationJson(String? name) => {
  'entityType': 'product',
  'entityId': 1,
  'languageId': 3,
  'properties': [
    {'property': 'name', 'defaultValue': 'Ball pen', 'value': name},
    {'property': 'shortDescription', 'defaultValue': 'Blue ink', 'value': null},
  ],
};

class _Repo implements LanguagesRepository {
  var languages = [
    _lang(id: 2, name: 'English', active: true, isDefault: true, missing: 0),
    _lang(),
  ];
  final created = <LanguageDraft>[];
  final saved = <(TranslationKey, Map<String, String?>)>[];
  final statuses = <(int, bool)>[];

  @override
  Future<Result<List<Language>>> list() async => Ok(languages);
  @override
  Future<Result<Language>> get(int id) async =>
      Ok(languages.firstWhere((l) => l.languageId == id));
  @override
  Future<Result<Language>> create(LanguageDraft draft) async {
    created.add(draft);
    return Ok(_lang(id: 9));
  }

  @override
  Future<Result<Language>> update(int id, Map<String, dynamic> changes) async =>
      Ok(languages.first);
  @override
  Future<Result<Language>> setActive(int id, bool isActive) async {
    statuses.add((id, isActive));
    return Ok(languages.first);
  }

  @override
  Future<Result<Language>> makeDefault(int id) async => Ok(languages.first);
  @override
  Future<Result<void>> delete(int id, {bool withTranslations = false}) async =>
      const Ok(null);
  @override
  Future<Result<Paged<LanguageResource>>> resources(
    int languageId, {
    ResourceStatus status = ResourceStatus.all,
    String search = '',
    int page = 1,
    int pageSize = 50,
  }) async => const Ok(
    Paged(items: [], pageNumber: 1, pageSize: 50, totalCount: 0, totalPages: 1),
  );
  @override
  Future<Result<SavedResource>> addResource(
    int languageId,
    String name,
    String value,
  ) => throw UnimplementedError();
  @override
  Future<Result<SavedResource>> updateResource(int id, String value) =>
      throw UnimplementedError();
  @override
  Future<Result<BulkResult>> saveResources(
    int languageId,
    Map<String, String> values,
  ) => throw UnimplementedError();
  @override
  Future<Result<void>> deleteResource(int id) => throw UnimplementedError();
  @override
  Future<Result<EntityTranslation>> translation(TranslationKey key) async =>
      Ok(translationFromJson(_translationJson('বল কলম')));
  @override
  Future<Result<EntityTranslation>> saveTranslation(
    TranslationKey key,
    Map<String, String?> values,
  ) async {
    saved.add((key, values));
    return Ok(translationFromJson(_translationJson(null)));
  }

  @override
  Future<Result<Paged<MissingTranslation>>> missing(
    MissingQuery query, {
    int page = 1,
    int pageSize = 50,
  }) async => const Ok(
    Paged(items: [], pageNumber: 1, pageSize: 50, totalCount: 0, totalPages: 1),
  );
}

Future<void> _pump(WidgetTester t, _Repo repo, Widget screen) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: [languagesRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => screen)],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('models', () {
    test('a language is read as the API sends it', () {
      final l = _lang();
      expect(l.languageId, 3);
      expect(l.nativeName, 'বাংলা');
      expect(l.missingResourceCount, 4);
      expect(l.hasTranslations, isTrue);
    });

    test('a new language sends a lower case code', () {
      final json = const LanguageDraft(
        name: 'Bengali',
        languageCode: 'BN',
      ).toCreateJson();
      expect(json['languageCode'], 'bn');
      expect(json['isActive'], false);
    });

    test('an update sends only what changed and never the code', () {
      final old = _lang();
      final changes = LanguageDraft(
        name: 'Bangla',
        languageCode: 'xx',
        nativeName: old.nativeName,
        locale: old.locale,
        flagImageFileName: old.flagImageFileName,
      ).changesFrom(old);
      expect(changes, {'name': 'Bangla'});
    });

    test('property keys read as words', () {
      expect(propertyLabel('shortDescription'), 'Short description');
      expect(
        TranslatableEntity.fromWire('home_slider'),
        TranslatableEntity.homeSlider,
      );
    });
  });

  group('data source', () {
    test('sends the documented requests', () async {
      final a = _Adapter(
        (o) => switch ((o.method, o.path)) {
          ('GET', '/admin/languages') => {
            'items': [_langJson()],
            'totalCount': 1,
          },
          ('GET', '/admin/language-resources') => {
            'items': [
              {
                'resourceName': 'cart.empty',
                'defaultValue': 'Your cart is empty',
                'resourceId': null,
                'value': null,
                'status': 'missing',
              },
            ],
            'pageNumber': 1,
            'pageSize': 50,
            'totalCount': 1,
            'totalPages': 1,
          },
          ('PUT', '/admin/languages/3/resources') => {
            'created': 2,
            'updated': 0,
          },
          ('GET' || 'PUT', '/admin/translations') => _translationJson(null),
          _ => _langJson(),
        },
      );
      final s = LanguagesRemoteDataSource(
        Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a,
      );
      expect((await s.list()).single.languageCode, 'bn');
      await s.setActive(3, true);
      await s.makeDefault(3);
      await s.delete(3);
      await s.delete(3, withTranslations: true);
      final r = await s.resources(
        3,
        status: ResourceStatus.missing,
        search: ' cart ',
        page: 1,
        pageSize: 50,
      );
      expect(r.items.single.isTranslated, isFalse);
      final bulk = await s.saveResources(3, {'cart.empty': 'খালি'});
      expect(bulk.created, 2);
      const key = TranslationKey(TranslatableEntity.product, 1, 3);
      await s.translation(key);
      await s.saveTranslation(key, {'name': null, 'shortDescription': 'নীল'});

      final calls = [for (final q in a.requests) '${q.method} ${q.path}'];
      expect(calls, [
        'GET /admin/languages',
        'PATCH /admin/languages/3/status',
        'POST /admin/languages/3/default',
        'DELETE /admin/languages/3',
        'DELETE /admin/languages/3',
        'GET /admin/language-resources',
        'PUT /admin/languages/3/resources',
        'GET /admin/translations',
        'PUT /admin/translations',
      ]);
      expect(a.requests[1].data, {'isActive': true});
      expect(a.requests[3].queryParameters, isEmpty);
      expect(a.requests[4].queryParameters, {'withTranslations': true});
      expect(a.requests[5].queryParameters, {
        'languageId': 3,
        'status': 'missing',
        'search': 'cart',
        'pageNumber': 1,
        'pageSize': 50,
      });
      expect(a.requests[6].data, {
        'items': [
          {'resourceName': 'cart.empty', 'resourceValue': 'খালি'},
        ],
      });
      expect(a.requests[7].queryParameters, {
        'entityType': 'product',
        'entityId': 1,
        'languageId': 3,
      });
      expect(a.requests[8].data, {
        'entityType': 'product',
        'entityId': 1,
        'languageId': 3,
        'values': {'name': null, 'shortDescription': 'নীল'},
      });
    });
  });

  group('screens', () {
    testWidgets('the list shows the default and what is missing', (t) async {
      await _pump(t, _Repo(), const Scaffold(body: LanguagesScreen()));
      expect(find.text('Default'), findsOneWidget);
      expect(find.textContaining('4 labels missing'), findsOneWidget);
    });

    testWidgets('the default language cannot be switched off', (t) async {
      final repo = _Repo();
      await _pump(t, repo, const Scaffold(body: LanguagesScreen()));
      final switches = t.widgetList<Switch>(find.byType(Switch)).toList();
      expect(switches.first.onChanged, isNull);
      expect(switches.last.onChanged, isNotNull);
    });

    testWidgets('a bad code is refused before any request', (t) async {
      final repo = _Repo();
      await _pump(t, repo, const LanguageFormScreen());
      await t.enterText(find.widgetWithText(AppTextField, 'Name *'), 'Bengali');
      await t.enterText(
        find.widgetWithText(AppTextField, 'Language code *'),
        'bengali',
      );
      await t.tap(find.text('Create language'));
      await t.pumpAndSettle();
      expect(find.text('Use a code like en, bn or pt-br'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('an emptied property is sent as null, the rest left out', (
      t,
    ) async {
      final repo = _Repo();
      await _pump(
        t,
        repo,
        const EntityTranslationScreen(
          keyOf: TranslationKey(TranslatableEntity.product, 1, 3),
        ),
      );
      await t.enterText(
        find.widgetWithText(AppTextField, 'In Bengali').first,
        '',
      );
      await t.tap(find.text('Save translation'));
      await t.pumpAndSettle();
      expect(repo.saved.single.$2, {'name': null});
    });
  });
}
