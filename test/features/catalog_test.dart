// The new catalog: paging, request bodies that replace records, and the screens
// where a mistake would write the wrong thing to the store.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rs_sta_admin_app/core/api/catalog.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/providers.dart';
import 'package:rs_sta_admin_app/features/catalog_groups/data/datasources/catalog_groups_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/catalog_groups/domain/entities/catalog_group.dart';
import 'package:rs_sta_admin_app/features/catalog_inventory/presentation/screens/stock_adjust_screen.dart';
import 'package:rs_sta_admin_app/features/catalog_products/presentation/screens/catalog_product_form_screen.dart';
import 'package:rs_sta_admin_app/features/catalog_variants/data/datasources/variants_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/catalog_variants/domain/entities/variant.dart';
import 'package:rs_sta_admin_app/features/orders/data/models/order_detail_model.dart';
import 'package:rs_sta_admin_app/features/orders/domain/entities/order_detail.dart';

typedef _Reply = ({int status, Map<String, Object?> body});

_Reply _ok(Object? data) =>
    (status: 200, body: {'success': true, 'message': 'OK', 'data': data});

/// Records every request and answers it with [reply].
class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final _Reply Function(RequestOptions) reply;
  final sent = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add(options);
    final r = reply(options);
    return ResponseBody.fromString(
      jsonEncode(r.body),
      r.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Adapter a) =>
    Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a;

Future<void> _pump(WidgetTester t, _Adapter adapter, Widget child) async {
  t.view.physicalSize = const Size(1400, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [dioProvider.overrideWithValue(_dio(adapter))],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => child)],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('a catalog list works out its pages from the total', () {
    final page = catalogPage(
      {
        'items': [
          {'a': 1},
        ],
        'totalCount': 41,
      },
      const ListParams(page: 2),
      (j) => j,
    );
    expect(page.totalPages, 3);
    expect(page.hasMore, isTrue);
  });

  test('a catalog search is sent as search, not q', () {
    final q = catalogQuery(const ListParams(query: ' pen '));
    expect(q['search'], 'pen');
    expect(q.containsKey('q'), isFalse);
  });

  test('every page of a picker list is fetched', () async {
    final adapter = _Adapter(
      (o) => _ok({
        'items': [
          {'n': o.queryParameters['pageNumber']},
        ],
        'totalCount': 2,
      }),
    );
    final all = await fetchAllPages(_dio(adapter), '/x', (j) => j['n'] as int);
    expect(all, [1, 2]);
  });

  test('a brand body has no category fields', () {
    const g = CatalogGroup(name: 'Matador', parentId: 3);
    expect(
      catalogGroupToJson(GroupKind.brand, g).containsKey('parentId'),
      isFalse,
    );
    expect(catalogGroupToJson(GroupKind.category, g)['parentId'], 3);
  });

  test('a price keeps its cost price; sale dates need a sale price', () {
    final json = priceToJson(
      Price(
        regularPrice: '1250.50',
        costPrice: '700',
        saleStartAt: DateTime.utc(2026, 12, 15),
      ),
    );
    expect(json, {'regularPrice': '1250.50', 'costPrice': '700'});
  });

  test('an edited order names variants by id and old lines by choices', () {
    final json = orderItemsEditToJson(
      OrderItemsEdit(
        updatedAt: DateTime.utc(2026, 12, 4, 12),
        lines: const [
          OrderLineInput(variantId: 12, quantity: 2),
          OrderLineInput(
            productId: 7,
            attributes: [
              (attributeId: 1, valueIds: [3]),
            ],
            quantity: 1,
            unitPrice: 20,
          ),
        ],
      ),
    );
    expect(json['updatedAt'], '2026-12-04T12:00:00.000Z');
    expect(json['items'], [
      {'variantId': 12, 'quantity': 2},
      {
        'productId': 7,
        'attributes': [
          {
            'attributeId': 1,
            'valueIds': [3],
          },
        ],
        'quantity': 1,
        'unitPrice': 20.0,
      },
    ]);
    expect(json.containsKey('orderShipping'), isFalse);
  });

  testWidgets('a retried stock adjustment keeps its requestId', (t) async {
    var attempts = 0;
    final adapter = _Adapter((o) {
      if (o.method == 'POST' && ++attempts == 1) {
        return (status: 500, body: {'success': false, 'message': 'Broken'});
      }
      return _ok([]);
    });
    await _pump(t, adapter, const StockAdjustScreen(variantId: 12));
    await t.enterText(find.widgetWithText(TextFormField, 'Quantity *'), '25');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();

    final bodies = [
      for (final r in adapter.sent)
        if (r.method == 'POST') r.data as Map<String, dynamic>,
    ];
    expect(bodies, hasLength(2));
    expect(bodies[0]['requestId'], bodies[1]['requestId']);
    expect(bodies[1]['items'], [
      {'variantId': 12, 'type': 'RECEIPT', 'quantity': 25},
    ]);
  });

  testWidgets('a refused publish lists what is missing', (t) async {
    final adapter = _Adapter((o) {
      if (o.method == 'PATCH') {
        return (
          status: 409,
          body: {
            'success': false,
            'message': 'The product cannot be published',
            'code': 'PRODUCT_NOT_PUBLISHABLE',
            'errors': ['Set the price of TEE-1'],
          },
        );
      }
      if (o.path == '/admin/catalog/products/5') {
        return _ok({
          'productId': 5,
          'name': 'Tee',
          'status': 'DRAFT',
          'productType': 'VARIABLE',
          'categories': <Object>[],
        });
      }
      return _ok({'items': <Object>[], 'totalCount': 0});
    });
    await _pump(t, adapter, const CatalogProductFormScreen(id: 5));
    await t.tap(find.text('Publish'));
    await t.pumpAndSettle();
    expect(find.textContaining('Set the price of TEE-1'), findsWidgets);
  });
}
