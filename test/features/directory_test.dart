import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/files/domain/exported_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/picked_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/transfer_control.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/directory_import_result.dart';
import 'package:rs_sta_admin_app/features/directory/data/models/district_detail_model.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/city.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_detail.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_summary.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/place_input.dart';
import 'package:rs_sta_admin_app/features/directory/domain/repositories/directory_repository.dart';
import 'package:rs_sta_admin_app/features/directory/presentation/providers/directory_providers.dart';
import 'package:rs_sta_admin_app/features/directory/presentation/screens/district_form_screen.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

class _Directory implements DirectoryRepository {
  _Directory(this.detail);
  DistrictDetail? detail;
  Result<void>? deleteCityResult;
  final savedDistricts = <(int?, PlaceInput)>[];
  final deletedDistricts = <int>[];
  final savedCities = <(int, int?, PlaceInput)>[];
  final deletedCities = <int>[];

  @override
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params) =>
      throw UnimplementedError();

  @override
  Future<Result<List<DistrictSummary>>> getPublishedDistricts() async =>
      const Ok([]);

  @override
  Future<Result<List<City>>> getPublishedCities(int districtId) async =>
      const Ok([]);

  @override
  Future<Result<DistrictDetail>> getDistrict(int districtId) async =>
      Ok(detail!);

  @override
  Future<Result<DistrictDetail>> saveDistrict(int? id, PlaceInput i) async {
    savedDistricts.add((id, i));
    final d = DistrictDetail(
      districtId: id ?? 9,
      name: i.name,
      published: i.published,
      displayOrder: i.displayOrder,
      cityCount: detail?.cities.length ?? 0,
      cities: detail?.cities ?? const [],
    );
    detail = d;
    return Ok(d);
  }

  @override
  Future<Result<void>> deleteDistrict(int districtId) async {
    deletedDistricts.add(districtId);
    return const Ok(null);
  }

  @override
  Future<Result<City>> getCity(int cityId) async =>
      Ok(detail!.cities.firstWhere((c) => c.cityId == cityId));

  @override
  Future<Result<City>> saveCity({
    required int districtId,
    int? cityId,
    required PlaceInput input,
  }) async {
    savedCities.add((districtId, cityId, input));
    final city = City(
      cityId: cityId ?? 50,
      districtId: districtId,
      name: input.name,
      published: input.published,
      displayOrder: input.displayOrder,
    );
    final d = detail!;
    final cities = [
      for (final c in d.cities)
        if (c.cityId != city.cityId) c,
      city,
    ];
    detail = DistrictDetail(
      districtId: d.districtId,
      name: d.name,
      published: d.published,
      displayOrder: d.displayOrder,
      cityCount: cities.length,
      cities: cities,
    );
    return Ok(city);
  }

  @override
  Future<Result<void>> deleteCity(int cityId) async {
    deletedCities.add(cityId);
    return deleteCityResult ?? const Ok(null);
  }

  @override
  Future<Result<DirectoryImportResult>> importCsv(
    PickedFile file, {
    required bool dryRun,
    ProgressListener? onProgress,
  }) => throw UnimplementedError();

  @override
  Future<Result<ExportedFile>> exportCsv({ProgressListener? onProgress}) =>
      throw UnimplementedError();
}

const _mirpur = City(
  cityId: 6,
  districtId: 14,
  name: 'Mirpur',
  published: true,
  displayOrder: 0,
);

DistrictDetail _dhaka({bool published = true, List<City> cities = const []}) =>
    DistrictDetail(
      districtId: 14,
      name: 'Dhaka',
      published: published,
      displayOrder: 1,
      cityCount: cities.length,
      cities: cities,
    );

Future<_Directory> _pump(WidgetTester t, {DistrictDetail? existing}) async {
  t.view.physicalSize = const Size(1000, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = _Directory(existing);
  await t.pumpWidget(
    ProviderScope(
      overrides: [directoryRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: existing == null
              ? '/directory/new'
              : '/directory/${existing.districtId}',
          routes: [
            GoRoute(
              path: '/directory',
              builder: (_, _) => const Scaffold(body: Text('District list')),
            ),
            GoRoute(
              path: '/directory/new',
              builder: (_, _) => const DistrictFormScreen(),
            ),
            GoRoute(
              path: '/directory/:id',
              builder: (_, s) => DistrictFormScreen(
                districtId: int.parse(s.pathParameters['id']!),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

Future<void> _openMenuDelete(WidgetTester t) async {
  await t.tap(find.byType(PopupMenuButton<String>));
  await t.pumpAndSettle();
  await t.tap(find.text('Delete'));
  await t.pumpAndSettle();
}

void main() {
  test('a district reads with its cities, and the body has three fields', () {
    final d = DistrictDetailModel.fromJson({
      'districtId': 14,
      'name': 'Dhaka',
      'published': false,
      'displayOrder': 2,
      'cityCount': 1,
      'cities': [
        {
          'cityId': 6,
          'districtId': 14,
          'name': 'Mirpur',
          'published': true,
          'displayOrder': 0,
        },
      ],
    });
    expect(d.cities.single.name, 'Mirpur');
    expect(d.deletable, isFalse);
    expect(
      placeInputToJson(const PlaceInput(name: 'Gazipur', displayOrder: 3)),
      {'name': 'Gazipur', 'published': true, 'displayOrder': 3},
    );
    expect(_dhaka(published: false).deletable, isTrue);
  });

  testWidgets('a new district needs a name, then opens for its cities', (
    t,
  ) async {
    final repo = await _pump(t);
    expect(find.text('New district'), findsOneWidget);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    expect(repo.savedDistricts, isEmpty);

    await t.enterText(find.widgetWithText(AppTextField, 'Name *'), 'Gazipur');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.savedDistricts.single;
    expect(id, isNull);
    expect(input.name, 'Gazipur');
    expect(input.published, isTrue);
    expect(find.text('Cities (0)'), findsOneWidget);
    expect(find.text('Add city'), findsOneWidget);
  });

  testWidgets('editing a district PUTs it and stays', (t) async {
    final repo = await _pump(t, existing: _dhaka(cities: [_mirpur]));
    expect(find.text('Mirpur'), findsOneWidget);
    await t.enterText(
      find.widgetWithText(AppTextField, 'Name *'),
      'Dhaka North',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.savedDistricts.single;
    expect(id, 14);
    expect(input.name, 'Dhaka North');
    expect(input.displayOrder, 1);
    expect(find.text('Cities (1)'), findsOneWidget);
  });

  testWidgets('a published district is not deleted', (t) async {
    final repo = await _pump(t, existing: _dhaka());
    await _openMenuDelete(t);
    expect(find.textContaining('Unpublish the district'), findsOneWidget);
    expect(repo.deletedDistricts, isEmpty);
  });

  testWidgets('an unpublished empty district is deleted after asking', (
    t,
  ) async {
    final repo = await _pump(t, existing: _dhaka(published: false));
    await _openMenuDelete(t);
    await t.tap(find.widgetWithText(FilledButton, 'Delete'));
    await t.pumpAndSettle();
    expect(repo.deletedDistricts, [14]);
    expect(find.text('District list'), findsOneWidget);
  });

  testWidgets('adding a city posts it to the district and lists it', (t) async {
    final repo = await _pump(t, existing: _dhaka());
    await t.tap(find.text('Add city'));
    await t.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    await t.enterText(
      find.descendant(
        of: dialog,
        matching: find.widgetWithText(AppTextField, 'Name *'),
      ),
      'Uttara',
    );
    await t.tap(find.widgetWithText(FilledButton, 'Add'));
    await t.pumpAndSettle();
    final (districtId, cityId, input) = repo.savedCities.single;
    expect(districtId, 14);
    expect(cityId, isNull);
    expect(input.name, 'Uttara');
    expect(find.text('Uttara'), findsOneWidget);
    expect(find.text('Cities (1)'), findsOneWidget);
  });

  testWidgets('a published city cannot be deleted from its dialog', (t) async {
    await _pump(t, existing: _dhaka(cities: [_mirpur]));
    await t.tap(find.text('Mirpur'));
    await t.pumpAndSettle();
    final delete = t.widget<TextButton>(
      find.widgetWithText(TextButton, 'Delete'),
    );
    expect(delete.onPressed, isNull);
    expect(find.textContaining('unpublish it and save first'), findsOneWidget);
  });

  testWidgets('a city in use shows why it was not deleted', (t) async {
    const hidden = City(
      cityId: 7,
      districtId: 14,
      name: 'Banani',
      published: false,
      displayOrder: 0,
    );
    final repo = await _pump(t, existing: _dhaka(cities: [hidden]));
    repo.deleteCityResult = const Err(
      ConflictFailure('The place is in use.', ['2 addresses use it.']),
    );
    await t.tap(find.text('Banani'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, 'Delete'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Delete'));
    await t.pumpAndSettle();
    expect(repo.deletedCities, [7]);
    expect(find.textContaining('2 addresses use it.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
