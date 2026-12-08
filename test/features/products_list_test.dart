import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/categories/domain/entities/category_summary.dart';
import 'package:rs_sta_admin_app/features/categories/presentation/providers/categories_providers.dart';
import 'package:rs_sta_admin_app/features/manufacturers/domain/entities/manufacturer_summary.dart';
import 'package:rs_sta_admin_app/features/manufacturers/presentation/providers/manufacturers_providers.dart';
import 'package:rs_sta_admin_app/features/products/domain/entities/product_detail.dart';
import 'package:rs_sta_admin_app/features/products/domain/entities/product_summary.dart';
import 'package:rs_sta_admin_app/features/products/domain/repositories/products_repository.dart';
import 'package:rs_sta_admin_app/features/products/presentation/providers/products_providers.dart';
import 'package:rs_sta_admin_app/features/products/presentation/screens/products_screen.dart';

ProductSummary _p(
  int id,
  String name, {
  bool published = true,
  int stock = 5,
}) => ProductSummary(
  productId: id,
  name: name,
  seName: name.toLowerCase(),
  sku: 'SKU-$id',
  price: 100,
  published: published,
  stockQuantity: stock,
  hasCombinations: false,
  updatedAt: null,
  categoryIds: const [2],
);

class _Repo implements ProductsRepository {
  final published = <(int, bool)>[];
  final stock = <(int, int)>[];
  final refuse = <int>{};

  @override
  Future<Result<Paged<ProductSummary>>> getProducts(ListParams params) async =>
      Ok(
        Paged(
          items: [
            _p(1, 'Ball pen'),
            _p(2, 'Notebook'),
            _p(3, 'Pencils', published: false, stock: 0),
          ],
          pageNumber: 1,
          pageSize: 20,
          totalCount: 3,
          totalPages: 1,
        ),
      );

  @override
  Future<Result<void>> setPublished(int id, bool value) async {
    if (refuse.contains(id)) {
      return const Err(ConflictFailure('Conflict.', ['It changed.']));
    }
    published.add((id, value));
    return const Ok(null);
  }

  @override
  Future<Result<void>> setStock(int id, int quantity) async {
    stock.add((id, quantity));
    return const Ok(null);
  }

  @override
  Future<Result<ProductDetail>> getProduct(int id) =>
      throw UnimplementedError();
  @override
  Future<Result<ProductDetail>> saveProduct(int? id, ProductInput input) =>
      throw UnimplementedError();
  @override
  Future<Result<void>> deleteProduct(int id) => throw UnimplementedError();
}

Future<_Repo> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1400, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = _Repo();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        productsRepositoryProvider.overrideWithValue(repo),
        categoriesListProvider.overrideWith(
          (_) async => const [
            CategorySummary(
              categoryId: 2,
              name: 'Pens',
              seName: 'pens',
              parentCategoryId: null,
              published: true,
              displayOrder: 0,
              showOnHomepage: false,
              includeInTopMenu: false,
            ),
          ],
        ),
        manufacturersListProvider.overrideWith(
          (_) async => const <ManufacturerSummary>[],
        ),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(body: ProductsScreen()),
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
  testWidgets('shows category names and hides a column on request', (t) async {
    await _pump(t);
    expect(find.text('Pens'), findsNWidgets(3));
    await t.tap(find.text('Columns'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(CheckboxMenuButton, 'Categories'));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(find.text('Pens'), findsNothing);
  });

  testWidgets('bulk hide runs once per published row and reports', (t) async {
    final repo = await _pump(t);
    // Header box ticks the whole page.
    await t.tap(find.byType(Checkbox).first);
    await t.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    await t.tap(find.widgetWithText(TextButton, 'Hide'));
    await t.pumpAndSettle();
    // Pencils is already hidden, so only two calls.
    expect(repo.published, [(1, false), (2, false)]);
    expect(find.text('Hidden: 2'), findsOneWidget);
    expect(find.textContaining('selected'), findsNothing);
  });

  testWidgets('a bulk failure is listed by name', (t) async {
    final repo = await _pump(t)
      ..refuse.add(2);
    await t.tap(find.byType(Checkbox).first);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, 'Hide'));
    // The bulk bar spins until the summary is closed, so pump by time.
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(repo.published, [(1, false)]);
    expect(find.text('1 of 2 done'), findsOneWidget);
    expect(find.text('Notebook'), findsWidgets);
    expect(find.text('It changed.'), findsOneWidget);
  });

  testWidgets('stock is edited in place', (t) async {
    final repo = await _pump(t);
    await t.tap(find.byIcon(Icons.edit_outlined).first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '42');
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(repo.stock, [(1, 42)]);
  });

  testWidgets('the published switch saves straight away', (t) async {
    final repo = await _pump(t);
    await t.tap(find.byType(Switch).last);
    await t.pumpAndSettle();
    expect(repo.published, [(3, true)]);
  });
}
