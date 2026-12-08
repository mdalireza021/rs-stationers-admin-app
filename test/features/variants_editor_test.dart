import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/features/products/data/models/product_detail_model.dart';
import 'package:rs_sta_admin_app/features/products/domain/entities/product_detail.dart';
import 'package:rs_sta_admin_app/features/products/presentation/screens/variants_editor_screen.dart';

const _size = ProductAttribute(
  attributeId: 1,
  name: 'Size',
  values: [
    AttributeValue(valueId: 1, name: 'S'),
    AttributeValue(valueId: 2, name: 'M', priceAdjustment: 50),
  ],
);

/// Opens the editor and records what Done returns.
Future<List<VariantsResult?>> _open(
  WidgetTester t, {
  List<ProductAttribute> attributes = const [_size],
  List<ProductCombination> combinations = const [],
}) async {
  t.view.physicalSize = const Size(1000, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final results = <VariantsResult?>[];
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => results.add(
              await Navigator.of(context).push<VariantsResult>(
                MaterialPageRoute(
                  builder: (_) => VariantsEditorScreen(
                    attributes: attributes,
                    combinations: combinations,
                  ),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  return results;
}

void main() {
  testWidgets('Generate all makes one variant per value, once', (t) async {
    final results = await _open(t);
    await t.tap(find.text('Generate all'));
    await t.pumpAndSettle();
    expect(find.text('Variants (2)'), findsOneWidget);

    await t.tap(find.text('Generate all')); // nothing new to add
    await t.pumpAndSettle();
    expect(find.text('Variants (2)'), findsOneWidget);

    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    final r = results.single!;
    expect(r.combinations.map((c) => c.key), ['1:1', '1:2']);
    expect(r.combinations.every((c) => c.stockQuantity == 0), isTrue);
    expect(r.attributes.single.values[1].priceAdjustment, 50);
  });

  testWidgets('an attribute with no name blocks Done and says why', (t) async {
    final results = await _open(t);
    await t.tap(find.text('Add attribute'));
    await t.pumpAndSettle();
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(find.textContaining('needs a name'), findsOneWidget);
    expect(results, isEmpty); // still open
  });

  testWidgets('removing a value used by a variant asks, then drops it', (
    t,
  ) async {
    final results = await _open(
      t,
      combinations: const [
        ProductCombination(
          selections: [AttributeSelection(1, 1)],
          stockQuantity: 4,
        ),
        ProductCombination(
          selections: [AttributeSelection(1, 2)],
          stockQuantity: 9,
        ),
      ],
    );
    await t.tap(find.byTooltip('Remove value').last);
    await t.pumpAndSettle();
    expect(find.textContaining('1 variant(s) use "M"'), findsOneWidget);
    await t.tap(find.text('Remove'));
    await t.pumpAndSettle();
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    final r = results.single!;
    expect(r.attributes.single.values.map((v) => v.name), ['S']);
    expect(r.combinations.single.stockQuantity, 4);
  });

  testWidgets('duplicate variants are rejected', (t) async {
    await _open(
      t,
      combinations: const [
        ProductCombination(
          selections: [AttributeSelection(1, 1)],
          stockQuantity: 1,
        ),
        ProductCombination(
          selections: [AttributeSelection(1, 1)],
          stockQuantity: 2,
        ),
      ],
    );
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(find.textContaining('repeats another variant'), findsOneWidget);
  });

  testWidgets('a variant with several values of one attribute is kept as is', (
    t,
  ) async {
    final results = await _open(
      t,
      combinations: const [
        ProductCombination(
          selections: [AttributeSelection(1, 1), AttributeSelection(1, 2)],
          stockQuantity: 3,
          sku: 'BOTH',
        ),
      ],
    );
    expect(find.textContaining('kept as they are'), findsOneWidget);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    final c = results.single!.combinations.single;
    expect(c.selections.map((s) => s.valueId), [1, 2]);
    expect(c.sku, 'BOTH');
  });

  test('typed attributes and variants survive a JSON round trip', () {
    final input = ProductInput(
      name: 'x',
      price: 1,
      catalog: const ProductCatalogData(
        attributes: [_size],
        combinations: [
          ProductCombination(
            selections: [AttributeSelection(1, 2)],
            sku: 'X-M',
            stockQuantity: 5,
            overriddenPrice: 99,
          ),
        ],
      ),
    );
    final back = productDetailFromJson({
      ...productInputToJson(input),
      'productId': 1,
    }).input.catalog;
    expect(back.attributes.single.values.last.priceAdjustment, 50);
    expect(back.combinations.single.overriddenPrice, 99);
    expect(back.combinations.single.key, '1:2');
  });
}
