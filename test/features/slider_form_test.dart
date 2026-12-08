import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/core/ui/forms/date_time_field.dart';
import 'package:rs_sta_admin_app/features/categories/data/models/category_detail_model.dart';
import 'package:rs_sta_admin_app/features/categories/domain/entities/category_detail.dart';
import 'package:rs_sta_admin_app/features/categories/domain/entities/category_summary.dart';
import 'package:rs_sta_admin_app/features/categories/domain/repositories/categories_repository.dart';
import 'package:rs_sta_admin_app/features/categories/presentation/providers/categories_providers.dart';
import 'package:rs_sta_admin_app/features/home_sliders/data/models/slider_detail_model.dart';
import 'package:rs_sta_admin_app/features/home_sliders/domain/entities/slider_detail.dart';
import 'package:rs_sta_admin_app/features/home_sliders/domain/entities/slider_summary.dart';
import 'package:rs_sta_admin_app/features/home_sliders/domain/repositories/home_sliders_repository.dart';
import 'package:rs_sta_admin_app/features/home_sliders/domain/usecases/slider_use_cases.dart';
import 'package:rs_sta_admin_app/features/home_sliders/presentation/providers/home_sliders_providers.dart';
import 'package:rs_sta_admin_app/features/home_sliders/presentation/screens/slider_form_screen.dart';

class _Sliders implements HomeSlidersRepository {
  _Sliders([this.detail]);
  SliderDetail? detail;
  Result<SliderDetail>? saveResult;
  final saved = <(int?, SliderInput)>[];
  final deleted = <int>[];

  @override
  Future<Result<List<SliderSummary>>> getSliders() async => const Ok([]);

  @override
  Future<Result<SliderDetail>> getSlider(int id) async => Ok(detail!);

  @override
  Future<Result<SliderDetail>> saveSlider(int? id, SliderInput input) async {
    saved.add((id, input));
    return saveResult ?? Ok(SliderDetail(sliderId: id ?? 9, input: input));
  }

  @override
  Future<Result<void>> deleteSlider(int id) async {
    deleted.add(id);
    return const Ok(null);
  }
}

class _Categories implements CategoriesRepository {
  @override
  Future<Result<List<CategorySummary>>> getCategories() async => const Ok([
    CategorySummary(
      categoryId: 4,
      name: 'Art supplies',
      seName: 'art',
      parentCategoryId: null,
      published: true,
      displayOrder: 0,
      showOnHomepage: false,
      includeInTopMenu: true,
    ),
  ]);

  @override
  Future<Result<CategoryDetail>> getCategory(int id) async =>
      Ok(categoryDetailFromJson({'categoryId': id, 'name': 'x'}));

  @override
  Future<Result<CategoryDetail>> saveCategory(int? id, CategoryInput i) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> deleteCategory(int id) => throw UnimplementedError();
}

final _existing = SliderDetail(
  sliderId: 3,
  input: SliderInput(
    pictureUrl: 'https://cdn.example.com/s.jpg',
    title: 'Back to school',
    linkType: SliderLinkType.category,
    entityId: 4,
    displayOrder: 2,
    startDate: DateTime.utc(2026, 12, 1),
  ),
);

Future<_Sliders> _pump(WidgetTester t, {SliderDetail? existing}) async {
  t.view.physicalSize = const Size(1000, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = _Sliders(existing);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        homeSlidersRepositoryProvider.overrideWithValue(repo),
        categoriesRepositoryProvider.overrideWithValue(_Categories()),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/form',
          routes: [
            GoRoute(
              path: '/form',
              builder: (_, _) => SliderFormScreen(sliderId: existing?.sliderId),
            ),
            GoRoute(
              path: '/sliders',
              builder: (_, _) => const Scaffold(body: Text('Slide list')),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

void main() {
  group('sliderInputToJson', () {
    test('sends entityId only for item links and url only for Url', () {
      const leftover = SliderInput(
        pictureUrl: 'https://x/p.jpg',
        linkType: SliderLinkType.none,
        entityId: 4,
        url: 'https://x',
      );
      final none = sliderInputToJson(leftover);
      expect(none['linkType'], 'None');
      expect(none['entityId'], isNull);
      expect(none['url'], isNull);

      final cat = sliderInputToJson(
        const SliderInput(
          pictureUrl: 'https://x/p.jpg',
          linkType: SliderLinkType.manufacturer,
          entityId: 6,
          url: 'https://x',
        ),
      );
      expect(cat['linkType'], 'Manufacturer');
      expect(cat['entityId'], 6);
      expect(cat['url'], isNull);

      final url = sliderInputToJson(
        const SliderInput(
          pictureUrl: 'https://x/p.jpg',
          linkType: SliderLinkType.url,
          entityId: 6,
          url: 'https://x/offers',
        ),
      );
      expect(url['entityId'], isNull);
      expect(url['url'], 'https://x/offers');
    });

    test('dates go out as UTC and come back the same', () {
      final start = DateTime.utc(2026, 11, 30, 18);
      final body = sliderInputToJson(
        SliderInput(pictureUrl: 'https://x/p.jpg', startDate: start),
      );
      expect(body['startDate'], '2026-11-30T18:00:00.000Z');
      expect(body['endDate'], isNull);
      final back = sliderDetailFromJson({'sliderId': 1, ...body});
      expect(back.input.startDate, start);
    });
  });

  test('slide status follows published and the schedule', () {
    final now = DateTime.utc(2026, 12, 8);
    SlideStatus at({bool published = true, DateTime? start, DateTime? end}) =>
        slideStatus(
          published: published,
          startDate: start,
          endDate: end,
          now: now,
        );
    expect(at(), SlideStatus.live);
    expect(at(published: false), SlideStatus.hidden);
    expect(at(start: DateTime.utc(2026, 12, 9)), SlideStatus.scheduled);
    expect(at(end: DateTime.utc(2026, 12, 8)), SlideStatus.expired);
    expect(
      at(start: DateTime.utc(2026, 12, 1), end: DateTime.utc(2027)),
      SlideStatus.live,
    );
  });

  test('a picked Dhaka time is stored as UTC', () {
    final utc = DateTimeField.fromDhaka(
      DateTime(2026, 12, 1),
      const TimeOfDay(hour: 9, minute: 30),
    );
    expect(utc, DateTime.utc(2026, 12, 1, 3, 30));
  });

  test('reordering saves only the slides that moved', () async {
    final repo = _Sliders();
    SliderInput at(int order) =>
        SliderInput(pictureUrl: 'https://x/$order.jpg', displayOrder: order);
    final failed = await ReorderSlidersUseCase(repo)([
      (sliderId: 1, input: at(0)),
      (sliderId: 3, input: at(2)),
      (sliderId: 2, input: at(1)),
    ]);
    expect(failed.getOrThrow(), 0);
    expect(
      [for (final (id, i) in repo.saved) (id, i.displayOrder)],
      [(3, 1), (2, 2)],
    );
  });

  testWidgets('a new slide needs a desktop picture', (t) async {
    final repo = await _pump(t);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Add a desktop picture'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('editing keeps the link and shows the category name', (t) async {
    final repo = await _pump(t, existing: _existing);
    expect(find.text('Edit slide'), findsOneWidget);
    expect(find.textContaining('Art supplies'), findsOneWidget);
    await t.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'School is back',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.saved.single;
    expect(id, 3);
    expect(input.title, 'School is back');
    expect(input.linkType, SliderLinkType.category);
    expect(input.entityId, 4);
    expect(input.startDate, DateTime.utc(2026, 12, 1));
    expect(find.text('Slide list'), findsOneWidget);
  });

  testWidgets('switching to a URL link asks for the URL and drops the item', (
    t,
  ) async {
    final repo = await _pump(t, existing: _existing);
    await t.tap(find.widgetWithText(ChoiceChip, 'URL'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    expect(repo.saved, isEmpty);

    await t.enterText(
      find.widgetWithText(TextFormField, 'URL *'),
      'https://rs.example.com/offers',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (_, input) = repo.saved.single;
    expect(input.linkType, SliderLinkType.url);
    expect(input.url, 'https://rs.example.com/offers');
    expect(input.entityId, isNull);
  });

  testWidgets('an item link needs an item', (t) async {
    final repo = await _pump(t, existing: _existing);
    await t.tap(find.widgetWithText(ChoiceChip, 'Product'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Choose a product'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('an end before the start is refused before saving', (t) async {
    final repo = await _pump(
      t,
      existing: SliderDetail(
        sliderId: 3,
        input: SliderInput(
          pictureUrl: 'https://cdn.example.com/s.jpg',
          startDate: DateTime.utc(2026, 12, 2),
          endDate: DateTime.utc(2026, 12, 1),
        ),
      ),
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Must be after the start'), findsWidgets);
    expect(repo.saved, isEmpty);
  });

  testWidgets('a refused save shows the reasons and stays', (t) async {
    final repo = await _pump(t, existing: _existing);
    repo.saveResult = const Err(
      ValidationFailure('Invalid slide.', ['entityId: Category 4 not found.']),
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('Category 4 not found'), findsWidgets);
    expect(find.text('Edit slide'), findsOneWidget);
  });

  testWidgets('delete asks first, then returns to the list', (t) async {
    final repo = await _pump(t, existing: _existing);
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Delete'));
    await t.pumpAndSettle();
    expect(repo.deleted, [3]);
    expect(find.text('Slide list'), findsOneWidget);
  });
}
