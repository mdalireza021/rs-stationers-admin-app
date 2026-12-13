import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/catalog_products/data/datasources/catalog_products_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/catalog_products/domain/entities/catalog_product.dart';
import 'package:rs_sta_admin_app/features/widget_zones/data/datasources/widget_zones_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/widget_zones/domain/entities/widget_zone.dart';
import 'package:rs_sta_admin_app/features/widget_zones/domain/repositories/widget_zones_repository.dart';
import 'package:rs_sta_admin_app/features/widget_zones/presentation/providers/widget_zones_providers.dart';
import 'package:rs_sta_admin_app/features/widget_zones/presentation/screens/widget_zone_details_screen.dart';
import 'package:rs_sta_admin_app/features/widget_zones/presentation/screens/widget_zone_form_screen.dart';
import 'package:rs_sta_admin_app/features/widget_zones/presentation/screens/widget_zones_screen.dart';
import 'package:rs_sta_admin_app/features/widget_zones/presentation/screens/zone_product_picker_screen.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

/// Records every request and answers from [answer] (status 200 by default).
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

Map<String, dynamic> _zoneJson({
  int id = 1,
  String name = 'Featured products',
  bool active = true,
  bool live = true,
  String? startsAt,
  String? endsAt,
  int count = 2,
  int unavailable = 1,
}) => {
  'zoneId': id,
  'name': name,
  'systemName': name.toLowerCase().replaceAll(' ', '-'),
  'description': 'Hand-picked',
  'isActive': active,
  'isLive': live,
  'displayOrder': id - 1,
  'startsAt': startsAt,
  'endsAt': endsAt,
  'productCount': count,
  'unavailableCount': unavailable,
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

Map<String, dynamic> _productJson(
  int id,
  String name, {
  String status = 'ACTIVE',
}) => {
  'productId': id,
  'name': name,
  'slug': name.toLowerCase().replaceAll(' ', '-'),
  'status': status,
  'productType': 'SIMPLE',
  'brand': {'brandId': 1, 'name': 'Acme'},
  'primaryCategory': {'categoryId': 2, 'name': 'Pens', 'isPrimary': true},
  'imageUrl': null,
  'variantCount': 1,
  'minPrice': '100.00',
  'maxPrice': '100.00',
  'availableQty': 5,
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

Map<String, dynamic> _zoneProductJson(
  int id,
  String name,
  int position, {
  String status = 'ACTIVE',
}) => {
  ..._productJson(id, name, status: status),
  'position': position,
  'isAvailable': status == 'ACTIVE',
  'assignedAt': '2026-12-02T00:00:00.000Z',
};

WidgetZone _zone({
  int id = 1,
  String name = 'Featured products',
  bool active = true,
  bool live = true,
  String? startsAt,
  String? endsAt,
}) => zoneFromJson(
  _zoneJson(
    id: id,
    name: name,
    active: active,
    live: live,
    startsAt: startsAt,
    endsAt: endsAt,
  ),
);

ZoneProduct _zp(
  int id,
  String name,
  int position, {
  String status = 'ACTIVE',
}) => zoneProductFromJson(_zoneProductJson(id, name, position, status: status));

Paged<T> _page<T>(List<T> items) => Paged(
  items: items,
  pageNumber: 1,
  pageSize: 20,
  totalCount: items.length,
  totalPages: 1,
);

class _Repo implements WidgetZonesRepository {
  var zones = [
    _zone(),
    _zone(id: 2, name: 'New arrivals', active: false, live: false),
  ];
  var held = [_zp(10, 'Blue pen', 0), _zp(11, 'Red pen', 1, status: 'DRAFT')];
  var candidateRows = [
    ProductCandidate(
      product: productSummaryFromJson(_productJson(20, 'Gel pen')),
      assigned: false,
    ),
    ProductCandidate(
      product: productSummaryFromJson(_productJson(10, 'Blue pen')),
      assigned: true,
    ),
  ];
  Failure? reorderFailure;

  final created = <WidgetZoneDraft>[];
  final updated = <(int, Map<String, dynamic>)>[];
  final reordered = <List<int>>[];
  final removed = <(int, int)>[];
  final added = <List<int>>[];
  final candidateQueries = <ListParams>[];

  ZoneProducts get _now => ZoneProducts(zones.first, held);

  @override
  Future<Result<List<WidgetZone>>> list() async => Ok(zones);

  @override
  Future<Result<WidgetZone>> get(int id) async =>
      Ok(zones.firstWhere((z) => z.zoneId == id));

  @override
  Future<Result<WidgetZone>> create(WidgetZoneDraft draft) async {
    created.add(draft);
    return Ok(_zone(id: 9, name: draft.name));
  }

  @override
  Future<Result<WidgetZone>> update(
    int id,
    Map<String, dynamic> changes,
  ) async {
    updated.add((id, changes));
    return Ok(zones.firstWhere((z) => z.zoneId == id));
  }

  @override
  Future<Result<WidgetZone>> setActive(int id, bool isActive) async =>
      Ok(zones.firstWhere((z) => z.zoneId == id));

  @override
  Future<Result<void>> delete(int id) async => const Ok(null);

  @override
  Future<Result<List<WidgetZone>>> reorder(List<int> zoneIds) async {
    reordered.add(zoneIds);
    return Ok(zones);
  }

  @override
  Future<Result<List<ZoneProduct>>> products(int id) async => Ok(held);

  @override
  Future<Result<ZoneProducts>> addProducts(int id, List<int> productIds) async {
    added.add(productIds);
    return Ok(_now);
  }

  @override
  Future<Result<ZoneProducts>> replaceProducts(
    int id,
    List<int> productIds,
  ) async => Ok(_now);

  @override
  Future<Result<ZoneProducts>> removeProducts(
    int id,
    List<int> productIds,
  ) async => Ok(_now);

  @override
  Future<Result<ZoneProducts>> reorderProducts(
    int id,
    List<int> productIds,
  ) async {
    reordered.add(productIds);
    if (reorderFailure != null) return Err(reorderFailure!);
    return Ok(_now);
  }

  @override
  Future<Result<ZoneProducts>> removeProduct(int id, int productId) async {
    removed.add((id, productId));
    return Ok(_now);
  }

  @override
  Future<Result<ZoneProducts>> moveProduct(
    int id,
    int productId,
    int position,
  ) async => Ok(_now);

  @override
  Future<Result<Paged<ProductCandidate>>> candidates(
    int id,
    ListParams params,
  ) async {
    candidateQueries.add(params);
    return Ok(_page(candidateRows));
  }
}

Future<void> _pump(WidgetTester t, _Repo repo, String at) async {
  t.view.physicalSize = const Size(1000, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: '/widget-zones',
        builder: (_, _) => const WidgetZonesScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const WidgetZoneFormScreen()),
          GoRoute(
            path: ':id',
            builder: (_, s) => WidgetZoneDetailsScreen(
              zoneId: int.parse(s.pathParameters['id']!),
            ),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, s) => WidgetZoneFormScreen(
                  id: int.parse(s.pathParameters['id']!),
                ),
              ),
              GoRoute(
                path: 'add-products',
                builder: (_, s) => ZoneProductPickerScreen(
                  zoneId: int.parse(s.pathParameters['id']!),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [widgetZonesRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await t.pumpAndSettle();
}

/// Drags the first product's handle down in small steps, as a finger would.
Future<void> _dragFirstDown(WidgetTester t) async {
  final g = await t.startGesture(
    t.getCenter(find.byIcon(Icons.drag_indicator_rounded).first),
  );
  for (var i = 0; i < 12; i++) {
    await g.moveBy(const Offset(0, 14));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await t.pumpAndSettle();
}

void main() {
  group('models', () {
    test('a zone is read as the API sends it', () {
      final z = _zone();
      expect(z.zoneId, 1);
      expect(z.systemName, 'featured-products');
      expect(z.productCount, 2);
      expect(z.unavailableCount, 1);
      expect(z.status, ZoneStatus.live);
    });

    test('the status tells live, scheduled, expired and inactive apart', () {
      expect(_zone(active: false, live: false).status, ZoneStatus.inactive);
      expect(
        _zone(live: false, startsAt: '2099-01-01T00:00:00.000Z').status,
        ZoneStatus.scheduled,
      );
      expect(
        _zone(live: false, endsAt: '2020-01-01T00:00:00.000Z').status,
        ZoneStatus.expired,
      );
    });

    test('a zone product keeps its place and availability', () {
      final p = _zp(11, 'Red pen', 1, status: 'DRAFT');
      expect(p.id, 11);
      expect(p.position, 1);
      expect(p.isAvailable, isFalse);
      expect(p.product.status, ProductStatus.draft);
    });

    test('a new zone leaves out what is blank', () {
      final body = WidgetZoneDraft(
        name: 'Sale',
        endsAt: DateTime.utc(2027, 1, 1),
      ).toCreateJson();
      expect(body, {
        'name': 'Sale',
        'displayOrder': 0,
        'endsAt': '2027-01-01T00:00:00.000Z',
        'isActive': true,
      });
    });

    test('editing sends only what changed, and null clears', () {
      final old = _zone(startsAt: '2026-12-20T00:00:00.000Z');
      WidgetZoneDraft draft({String? description, DateTime? startsAt}) =>
          WidgetZoneDraft(
            name: old.name,
            systemName: old.systemName,
            description: description,
            displayOrder: old.displayOrder,
            startsAt: startsAt,
          );
      // Same instant: nothing to send.
      expect(
        draft(
          description: 'Hand-picked',
          startsAt: DateTime.utc(2026, 12, 20),
        ).changesFrom(old),
        isEmpty,
      );
      expect(draft(description: 'Hand-picked').changesFrom(old), {
        'startsAt': null,
      });
      expect(draft(startsAt: DateTime.utc(2026, 12, 20)).changesFrom(old), {
        'description': null,
      });
    });
  });

  group('remote data source', () {
    test('sends the documented requests', () async {
      Map<String, dynamic> both() => {
        'zone': _zoneJson(),
        'products': [_zoneProductJson(10, 'Blue pen', 0)],
      };
      final a = _Adapter(
        (o) => switch ((o.method, o.path)) {
          ('GET', '/admin/widget-zones') => {
            'items': [_zoneJson()],
            'totalCount': 1,
          },
          ('PUT', '/admin/widget-zones/order') => [_zoneJson()],
          ('DELETE', '/admin/widget-zones/1') => null,
          ('GET', '/admin/widget-zones/1/products') => {
            'items': [_zoneProductJson(10, 'Blue pen', 0)],
            'totalCount': 1,
          },
          ('GET', '/admin/widget-zones/1/product-candidates') => {
            'items': [
              {..._productJson(20, 'Gel pen'), 'assigned': true},
            ],
            'totalCount': 1,
          },
          (_, final p) when p.contains('/products') => both(),
          _ => _zoneJson(),
        },
      );
      final s = WidgetZonesRemoteDataSource(
        Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a,
      );

      final zones = await s.list();
      expect(zones.single.name, 'Featured products');
      await s.get(1);
      await s.create(const WidgetZoneDraft(name: 'Sale'));
      await s.update(1, {'name': 'x'});
      await s.setActive(1, false);
      await s.delete(1);
      expect((await s.reorder([2, 1])).single.zoneId, 1);
      expect((await s.products(1)).single.position, 0);
      await s.addProducts(1, [10, 11]);
      await s.replaceProducts(1, [11]);
      await s.removeProducts(1, [10]);
      await s.reorderProducts(1, [11, 10]);
      await s.removeProduct(1, 10);
      final moved = await s.moveProduct(1, 10, 3);
      expect(moved.products.single.id, 10);
      final candidates = await s.candidates(
        1,
        const ListParams(query: ' pen ', extra: {'status': 'ACTIVE'}),
      );
      expect(candidates.items.single.assigned, isTrue);

      final calls = [for (final r in a.requests) '${r.method} ${r.path}'];
      expect(calls, [
        'GET /admin/widget-zones',
        'GET /admin/widget-zones/1',
        'POST /admin/widget-zones',
        'PATCH /admin/widget-zones/1',
        'PATCH /admin/widget-zones/1/status',
        'DELETE /admin/widget-zones/1',
        'PUT /admin/widget-zones/order',
        'GET /admin/widget-zones/1/products',
        'POST /admin/widget-zones/1/products',
        'PUT /admin/widget-zones/1/products',
        'DELETE /admin/widget-zones/1/products',
        'PUT /admin/widget-zones/1/products/order',
        'DELETE /admin/widget-zones/1/products/10',
        'PATCH /admin/widget-zones/1/products/10/position',
        'GET /admin/widget-zones/1/product-candidates',
      ]);
      Object? body(int i) => a.requests[i].data;
      expect(body(4), {'isActive': false});
      expect(body(6), {
        'zoneIds': [2, 1],
      });
      expect(body(8), {
        'productIds': [10, 11],
      });
      // The ids of a bulk remove travel in the DELETE body.
      expect(body(10), {
        'productIds': [10],
      });
      expect(body(11), {
        'productIds': [11, 10],
      });
      expect(body(13), {'position': 3});
      expect(a.requests[14].queryParameters, {
        'pageNumber': 1,
        'pageSize': 20,
        'search': 'pen',
        'status': 'ACTIVE',
      });
    });
  });

  group('zone list', () {
    testWidgets('shows each zone with its state and counts', (t) async {
      await _pump(t, _Repo(), '/widget-zones');
      expect(find.text('Featured products'), findsOneWidget);
      expect(find.text('New arrivals'), findsOneWidget);
      expect(find.text('Live'), findsWidgets);
      expect(find.textContaining('2 products, 1 hidden'), findsWidgets);
    });

    testWidgets('search narrows the list', (t) async {
      await _pump(t, _Repo(), '/widget-zones');
      await t.enterText(find.byType(TextField), 'arrivals');
      await t.pumpAndSettle();
      expect(find.text('Featured products'), findsNothing);
      expect(find.text('New arrivals'), findsOneWidget);
    });

    testWidgets('tapping a zone opens it', (t) async {
      await _pump(t, _Repo(), '/widget-zones');
      await t.tap(find.text('Featured products'));
      await t.pumpAndSettle();
      expect(find.text('Products (2)'), findsOneWidget);
    });
  });

  group('zone form', () {
    testWidgets('a bad system name is refused before any request', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/widget-zones/new');
      await t.enterText(
        find.widgetWithText(AppTextField, 'Name *'),
        'Summer sale',
      );
      await t.enterText(
        find.widgetWithText(AppTextField, 'System name'),
        'Summer Sale!',
      );
      await t.tap(find.text('Create zone'));
      await t.pumpAndSettle();
      expect(find.textContaining('single hyphens only'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('creates the zone and opens it', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/widget-zones/new');
      await t.enterText(
        find.widgetWithText(AppTextField, 'Name *'),
        'Summer sale',
      );
      await t.tap(find.text('Create zone'));
      await t.pumpAndSettle();
      expect(repo.created.single.name, 'Summer sale');
      expect(repo.created.single.systemName, isNull);
      expect(repo.created.single.isActive, isTrue);
    });

    testWidgets('saving with no change sends nothing', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/widget-zones/1/edit');
      await t.tap(find.text('Save changes'));
      await t.pumpAndSettle();
      expect(repo.updated, isEmpty);
    });

    testWidgets('a renamed zone sends only its name', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/widget-zones/1/edit');
      await t.enterText(
        find.widgetWithText(AppTextField, 'Name *'),
        'Top picks',
      );
      await t.tap(find.text('Save changes'));
      await t.pumpAndSettle();
      expect(repo.updated.single.$1, 1);
      expect(repo.updated.single.$2, {'name': 'Top picks'});
    });
  });

  group('zone details', () {
    testWidgets('lists the products and flags the hidden ones', (t) async {
      await _pump(t, _Repo(), '/widget-zones/1');
      expect(find.text('Blue pen'), findsOneWidget);
      expect(find.text('Red pen'), findsOneWidget);
      expect(find.text('Shown'), findsOneWidget);
      expect(find.textContaining('Hidden'), findsWidgets);
      expect(find.textContaining('customers do not see them'), findsOneWidget);
    });

    testWidgets('removing a product asks first, then removes it', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/widget-zones/1');
      await t.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('Blue pen'),
            matching: find.byType(Card),
          ),
          matching: find.byType(PopupMenuButton<String>),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Remove').last);
      await t.pumpAndSettle();
      expect(repo.removed, isEmpty);
      await t.tap(find.text('Remove').last);
      await t.pumpAndSettle();
      expect(repo.removed.single, (1, 10));
    });

    testWidgets('dragging products offers to save the new order', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/widget-zones/1');
      await _dragFirstDown(t);
      await t.pumpAndSettle();
      expect(find.text('Save order'), findsOneWidget);
      await t.tap(find.text('Save order'));
      await t.pumpAndSettle();
      expect(repo.reordered.single, [11, 10]);
      expect(find.text('Save order'), findsNothing);
    });

    testWidgets('a failed order save keeps the dragged order', (t) async {
      final repo = _Repo()..reorderFailure = const ConflictFailure('Busy');
      await _pump(t, repo, '/widget-zones/1');
      await _dragFirstDown(t);
      await t.pumpAndSettle();
      await t.tap(find.text('Save order'));
      await t.pumpAndSettle();
      expect(find.text('Save order'), findsOneWidget);
    });
  });

  group('product picker', () {
    testWidgets('products already in the zone cannot be picked', (t) async {
      await _pump(t, _Repo(), '/widget-zones/1/add-products');
      expect(find.text('Gel pen'), findsOneWidget);
      expect(find.text('In zone'), findsOneWidget);
    });

    testWidgets('adds the chosen products', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/widget-zones/1/add-products');
      expect(find.textContaining('Add 1 product'), findsNothing);
      await t.tap(find.text('Gel pen'));
      await t.pumpAndSettle();
      await t.tap(find.text('Add 1 product'));
      await t.pumpAndSettle();
      expect(repo.added.single, [20]);
    });

    testWidgets('searching asks the server', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/widget-zones/1/add-products');
      await t.enterText(find.byType(TextField), 'gel');
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      expect(repo.candidateQueries.last.query, 'gel');
      expect(repo.candidateQueries.last.page, 1);
    });
  });
}
