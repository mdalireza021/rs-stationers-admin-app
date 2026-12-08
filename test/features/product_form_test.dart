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
import 'package:rs_sta_admin_app/features/products/data/models/product_detail_model.dart';
import 'package:rs_sta_admin_app/features/products/domain/entities/product_detail.dart';
import 'package:rs_sta_admin_app/features/products/domain/entities/product_summary.dart';
import 'package:rs_sta_admin_app/features/products/domain/repositories/products_repository.dart';
import 'package:rs_sta_admin_app/features/products/presentation/providers/products_providers.dart';
import 'package:rs_sta_admin_app/features/products/presentation/screens/product_form_screen.dart';
import 'package:rs_sta_admin_app/features/products/presentation/widgets/product_pictures_editor.dart';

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

Future<_Repo> _pump(
  WidgetTester t, {
  int? id,
  bool variants = true,
  void Function(Map<String, dynamic> json)? tweak,
}) async {
  t.view.physicalSize = const Size(900, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final json = _json();
  if (!variants) json['combinations'] = [];
  tweak?.call(json);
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
    expect(find.text('Required'), findsNWidgets(2)); // name and price
    expect(repo.saved, isEmpty);

    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Pen');
    await t.enterText(find.widgetWithText(TextFormField, 'Price *'), '-5');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Not below 0'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('creating sends stock and published', (t) async {
    final repo = await _pump(t);
    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Pen');
    await t.enterText(find.widgetWithText(TextFormField, 'Price *'), '25.5');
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

  group('pictures', () {
    const a = ProductPicture(pictureId: 3, imageUrl: 'https://x/a.jpg');
    const b = ProductPicture(pictureId: 7, imageUrl: 'https://x/b.jpg');
    const c = ProductPicture(pictureId: 5, imageUrl: 'https://x/c.jpg');

    test('a new picture takes the next free id', () {
      expect(nextPictureId(const []), 1);
      expect(nextPictureId(const [a, b, c]), 8);
    });

    test('moving renumbers the display order and keeps ids', () {
      final moved = movePicture(const [a, b, c], 2, 0);
      expect([for (final p in moved) p.pictureId], [5, 3, 7]);
      expect([for (final p in moved) p.displayOrder], [0, 1, 2]);
    });

    test('pictures and specifications go back out with every field', () {
      final d = productDetailFromJson({
        ..._json(),
        'pictures': [
          {
            'pictureId': 4,
            'imageUrl': 'https://x/i.jpg',
            'thumbImageUrl': 'https://x/t.jpg',
            'fullSizeImageUrl': 'https://x/f.jpg',
            'title': 'Front',
            'alternateText': 'White sneaker',
            'displayOrder': 1,
          },
        ],
        'specifications': [
          {'name': 'Material', 'value': 'Canvas', 'displayOrder': 0},
        ],
      });
      final body = productInputToJson(d.input);
      expect(body['pictures'], [
        {
          'pictureId': 4,
          'imageUrl': 'https://x/i.jpg',
          'thumbImageUrl': 'https://x/t.jpg',
          'fullSizeImageUrl': 'https://x/f.jpg',
          'title': 'Front',
          'alternateText': 'White sneaker',
          'displayOrder': 1,
        },
      ]);
      expect(body['specifications'], [
        {'name': 'Material', 'value': 'Canvas', 'displayOrder': 0},
      ]);
    });
  });

  testWidgets('specification rows are saved in order, blank ones dropped', (
    t,
  ) async {
    final repo = await _pump(t, id: 7);
    await t.ensureVisible(find.text('Add row'));
    await t.tap(find.text('Add row'));
    await t.pumpAndSettle();
    await t.tap(find.text('Add row'));
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextFormField, 'Name').first,
      'Material',
    );
    await t.enterText(
      find.widgetWithText(TextFormField, 'Value').first,
      'Canvas',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final specs = repo.saved.single.$2.catalog.specifications;
    expect(specs, hasLength(1));
    expect(specs.single.name, 'Material');
    expect(specs.single.value, 'Canvas');
    expect(specs.single.displayOrder, 0);
  });

  testWidgets('a specification value without a name is refused', (t) async {
    final repo = await _pump(t, id: 7);
    await t.ensureVisible(find.text('Add row'));
    await t.tap(find.text('Add row'));
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextFormField, 'Value').first,
      'Canvas',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Name the value'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('removing a picture in use clears it from values and variants', (
    t,
  ) async {
    final repo = await _pump(
      t,
      id: 7,
      tweak: (j) {
        ((j['attributes'] as List).first['values'] as List).first['pictureId'] =
            1;
        (j['combinations'] as List).first['pictureId'] = 1;
      },
    );
    final remove = find.byTooltip('Remove picture');
    await t.ensureVisible(remove);
    await t.tap(remove);
    await t.pumpAndSettle();
    expect(find.text('Remove picture'), findsWidgets);
    await t.tap(find.widgetWithText(FilledButton, 'Remove'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final catalog = repo.saved.single.$2.catalog;
    expect(catalog.pictures, isEmpty);
    expect(catalog.attributes.single.values.single.pictureId, isNull);
    expect(catalog.combinations.single.pictureId, isNull);
  });
}
