import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/categories/data/models/category_detail_model.dart';
import 'package:rs_sta_admin_app/features/categories/domain/entities/category_detail.dart';
import 'package:rs_sta_admin_app/features/categories/domain/entities/category_summary.dart';
import 'package:rs_sta_admin_app/features/categories/domain/repositories/categories_repository.dart';
import 'package:rs_sta_admin_app/features/categories/presentation/providers/categories_providers.dart';
import 'package:rs_sta_admin_app/features/categories/presentation/screens/category_form_screen.dart';

CategorySummary _cat(int id, String name, {int? parent}) => CategorySummary(
  categoryId: id,
  name: name,
  seName: name.toLowerCase(),
  parentCategoryId: parent,
  published: true,
  displayOrder: 0,
  showOnHomepage: false,
  includeInTopMenu: true,
);

// 1 Stationery > 2 Notebooks > 3 Ruled ; 4 Art
final _all = [
  _cat(1, 'Stationery'),
  _cat(2, 'Notebooks', parent: 1),
  _cat(3, 'Ruled', parent: 2),
  _cat(4, 'Art'),
];

class _Repo implements CategoriesRepository {
  Result<CategoryDetail>? saveResult;
  final saved = <(int?, CategoryInput)>[];
  final deleted = <int>[];

  @override
  Future<Result<CategoryDetail>> getCategory(int id) async => Ok(
    categoryDetailFromJson({
      'categoryId': id,
      'name': 'Notebooks',
      'seName': 'notebooks',
      'parentCategoryId': 1,
      'published': true,
      'displayOrder': 2,
      'showOnHomepage': false,
      'includeInTopMenu': true,
    }),
  );

  @override
  Future<Result<CategoryDetail>> saveCategory(
    int? id,
    CategoryInput input,
  ) async {
    saved.add((id, input));
    return saveResult ?? Ok(CategoryDetail(categoryId: id ?? 9, input: input));
  }

  @override
  Future<Result<void>> deleteCategory(int id) async {
    deleted.add(id);
    return const Ok(null);
  }

  @override
  Future<Result<List<CategorySummary>>> getCategories() async => Ok(_all);
}

Future<_Repo> _pump(WidgetTester t, {int? id}) async {
  t.view.physicalSize = const Size(900, 2000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = _Repo();
  await t.pumpWidget(
    ProviderScope(
      overrides: [categoriesRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/form',
          routes: [
            GoRoute(
              path: '/form',
              builder: (_, _) => CategoryFormScreen(categoryId: id),
            ),
            GoRoute(
              path: '/categories',
              builder: (_, _) => const Scaffold(body: Text('Category list')),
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
  test('categoryBranch is the category and everything below it', () {
    expect(categoryBranch(_all, 2), {2, 3});
    expect(categoryBranch(_all, 1), {1, 2, 3});
    expect(categoryBranch(_all, 4), {4});
  });

  testWidgets('name is required', (t) async {
    final repo = await _pump(t);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('creating sends the defaults and returns to the list', (t) async {
    final repo = await _pump(t);
    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Pens');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.saved.single;
    expect(id, isNull);
    expect(input.name, 'Pens');
    expect(input.seName, isNull);
    expect(input.parentCategoryId, isNull);
    expect(input.published, isTrue);
    expect(input.includeInTopMenu, isTrue);
    expect(find.text('Category list'), findsOneWidget);
  });

  testWidgets('editing keeps the loaded values and saves changes', (t) async {
    final repo = await _pump(t, id: 2);
    expect(find.text('Edit category'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Books');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.saved.single;
    expect(id, 2);
    expect(input.name, 'Books');
    expect(input.parentCategoryId, 1);
    expect(input.displayOrder, 2);
  });

  testWidgets('the parent list excludes the category and its descendants', (
    t,
  ) async {
    await _pump(t, id: 2);
    await t.tap(find.byType(DropdownButtonFormField<int?>));
    await t.pumpAndSettle();
    expect(find.text('Art').hitTestable(), findsOneWidget);
    expect(find.text('Stationery').hitTestable(), findsWidgets);
    expect(find.text('Ruled'), findsNothing);
    // Only the name field shows it, not the parent menu.
    expect(find.text('Notebooks'), findsOneWidget);
  });

  testWidgets('a 409 on the slug is shown and the form stays', (t) async {
    final repo = await _pump(t);
    repo.saveResult = const Err(
      ConflictFailure('Conflict.', ['The slug "pens" is already used.']),
    );
    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Pens');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('already used'), findsOneWidget);
    expect(find.text('New category'), findsOneWidget);
  });

  testWidgets('deleting asks first, then removes it', (t) async {
    final repo = await _pump(t, id: 2);
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete').last);
    await t.pumpAndSettle();
    expect(repo.deleted, isEmpty);
    await t.tap(find.widgetWithText(FilledButton, 'Delete'));
    await t.pumpAndSettle();
    expect(repo.deleted, [2]);
    expect(find.text('Category list'), findsOneWidget);
  });
}
