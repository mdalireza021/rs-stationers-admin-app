import 'package:flutter/material.dart';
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
import 'package:rs_sta_admin_app/features/products/data/models/product_detail_model.dart';
import 'package:rs_sta_admin_app/features/products/domain/entities/product_detail.dart';
import 'package:rs_sta_admin_app/features/products/domain/entities/product_summary.dart';
import 'package:rs_sta_admin_app/features/products/domain/repositories/products_repository.dart';
import 'package:rs_sta_admin_app/features/products/presentation/providers/products_providers.dart';
import 'package:rs_sta_admin_app/features/products/presentation/screens/product_form_screen.dart';

Map<String, dynamic> _json() => {
  'productId': 7,
  'name': 'Sneaker',
  'seName': 'sneaker',
  'published': true,
  'shortDescription': null,
  'fullDescription': null,
  'sku': 'SNK',
  'price': 1450,
  'oldPrice': null,
  'stockQuantity': 5,
  'orderMinimumQuantity': 1,
  'orderMaximumQuantity': 10,
  'categoryIds': [2],
  'manufacturerIds': [],
  'tags': ['casual'],
  'pictures': [
    {'pictureId': 1, 'imageUrl': 'https://x/y.jpg'},
  ],
  'specifications': [],
  'attributes': [
    {
      'attributeId': 1,
      'name': 'Size',
      'values': [
        {'valueId': 12, 'name': 'L', 'pictureId': 0},
      ],
    },
  ],
  'combinations': [
    {
      'attributes': [
        {'attributeId': 1, 'valueId': 12},
      ],
      'sku': 'SNK-L',
      'stockQuantity': 3,
      'overriddenPrice': 0,
      'overriddenOldPrice': 0,
      'pictureId': 0,
      'attributesKey': '1:12',
    },
  ],
  'updatedAt': '2026-01-01T00:00:00.000Z',
};

class _Repo implements ProductsRepository {
  _Repo(this.detail);
  ProductDetail detail;
  Result<ProductDetail>? saveResult;
  final saved = <(int?, ProductInput)>[];
  final stock = <int>[];
  final deleted = <int>[];

  @override
  Future<Result<ProductDetail>> getProduct(int id) async => Ok(detail);

  @override
  Future<Result<ProductDetail>> saveProduct(int? id, ProductInput input) async {
    saved.add((id, input));
    return saveResult ?? Ok(detail);
  }

  @override
  Future<Result<void>> deleteProduct(int id) async {
    deleted.add(id);
    return const Ok(null);
  }

  @override
  Future<Result<void>> setPublished(int id, bool published) async =>
      const Ok(null);

  @override
  Future<Result<void>> setStock(int id, int quantity) async {
    stock.add(quantity);
    return const Ok(null);
  }

  @override
  Future<Result<Paged<ProductSummary>>> getProducts(ListParams params) =>
      throw UnimplementedError();
}

Future<_Repo> _pump(WidgetTester t, {int? id, bool variants = true}) async {
  t.view.physicalSize = const Size(900, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final json = _json();
  if (!variants) json['combinations'] = [];
  final repo = _Repo(productDetailFromJson(json));
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        productsRepositoryProvider.overrideWithValue(repo),
        categoriesListProvider.overrideWith(
          (_) async => const [
            CategorySummary(
              categoryId: 2,
              name: 'Shoes',
              seName: 'shoes',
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
          initialLocation: '/form',
          routes: [
            GoRoute(
              path: '/form',
              builder: (_, _) => ProductFormScreen(productId: id),
            ),
            GoRoute(
              path: '/products',
              builder: (_, _) => const Scaffold(body: Text('Product list')),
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
  test('request body keeps nested data but drops values the API refuses', () {
    final body = productInputToJson(productDetailFromJson(_json()).input);
    final combo = (body['combinations'] as List).single as Map;
    expect(combo.containsKey('attributesKey'), isFalse);
    expect(combo['overriddenPrice'], isNull);
    expect(combo['pictureId'], isNull);
    expect(combo['sku'], 'SNK-L');
    final value =
        ((body['attributes'] as List).single['values'] as List).single;
    expect(value['pictureId'], isNull);
    expect(body['pictures'], hasLength(1));
    // Stock and published are left out so an edit keeps the stored ones.
    expect(body.containsKey('stockQuantity'), isFalse);
    expect(body.containsKey('published'), isFalse);
  });

  testWidgets('editing saves the form fields and keeps variants', (t) async {
    final repo = await _pump(t, id: 7);
    expect(find.text('Shoes'), findsOneWidget); // category chip
    await t.enterText(
      find.widgetWithText(TextFormField, 'Name *'),
      'Sneaker 2',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.saved.single;
    expect(id, 7);
    expect(input.name, 'Sneaker 2');
    expect(input.categoryIds, [2]);
    expect(input.published, isNull);
    expect(input.stockQuantity, isNull);
    expect(input.catalog.combinations, hasLength(1));
    // Untouched variants leave their stock out so the server keeps it.
    expect(input.catalog.combinations.single.stockQuantity, isNull);
    expect(find.text('Product list'), findsOneWidget); // back to the list
  });

  testWidgets('invalid input blocks the save', (t) async {
    final repo = await _pump(t);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    expect(repo.saved, isEmpty);

    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Pen');
    await t.enterText(find.widgetWithText(TextFormField, 'Price (৳) *'), '-5');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Not below 0'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('creating sends stock and published', (t) async {
    final repo = await _pump(t);
    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Pen');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Price (৳) *'),
      '25.5',
    );
    await t.enterText(find.widgetWithText(TextFormField, 'Stock'), '40');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.saved.single;
    expect(id, isNull);
    expect(input.price, 25.5);
    expect(input.stockQuantity, 40);
    expect(input.published, isTrue);
  });

  testWidgets('server validation errors are listed and the form stays', (
    t,
  ) async {
    final repo = await _pump(t, id: 7);
    repo.saveResult = const Err(
      ValidationFailure('Some values are not valid.', [
        'Category 9 does not exist.',
      ]),
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('Category 9 does not exist.'), findsOneWidget);
    expect(find.text('Edit product'), findsOneWidget);
  });

  testWidgets('stock is updated on its own', (t) async {
    final repo = await _pump(t, id: 7, variants: false);
    await t.enterText(find.widgetWithText(TextFormField, 'Stock'), '12');
    await t.tap(find.text('Update stock'));
    await t.pumpAndSettle();
    expect(repo.stock, [12]);
    expect(repo.saved, isEmpty);
  });
}
