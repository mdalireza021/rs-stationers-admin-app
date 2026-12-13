import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/shipping/data/datasources/shipping_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/shipping/domain/entities/shipping_district.dart';
import 'package:rs_sta_admin_app/features/shipping/domain/entities/shipping_method.dart';
import 'package:rs_sta_admin_app/features/shipping/domain/repositories/shipping_repository.dart';
import 'package:rs_sta_admin_app/features/shipping/domain/usecases/shipping_use_cases.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/providers/shipping_providers.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/screens/shipping_districts_screen.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/screens/shipping_method_screen.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/screens/shipping_screen.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/widgets/charge_field.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/widgets/unmapped_districts_card.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

/// Records every request and answers from [answer].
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
    return ResponseBody.fromBytes(
      utf8.encode(
        jsonEncode({'success': true, 'message': 'ok', 'data': answer(options)}),
      ),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ShippingMethod _method(
  int id,
  String name, {
  double charge = 80,
  int version = 1,
  int districts = 1,
  bool active = true,
  bool archived = false,
}) => ShippingMethod(
  shippingMethodId: id,
  name: name,
  description: null,
  displayOrder: id,
  active: active,
  charge: charge,
  priceVersion: version,
  districtCount: districts,
  archived: archived,
);

class _Repo implements ShippingRepository {
  var methods = [
    _method(1, 'Inside Dhaka'),
    _method(2, 'Outside Dhaka', charge: 150),
    _method(3, 'Old', districts: 0, archived: true),
  ];
  var districts = const [
    ShippingDistrict(
      districtId: 14,
      name: 'Dhaka',
      published: true,
      shippingMethodId: 1,
      shippingMethodName: 'Inside Dhaka',
      charge: 80,
    ),
    ShippingDistrict(districtId: 19, name: 'Gazipur', published: true),
    ShippingDistrict(districtId: 20, name: 'Bhola', published: false),
  ];

  final created = <(ShippingMethodInput, double)>[];
  final updated = <(int, ShippingMethodInput)>[];
  final statuses = <(int, bool)>[];
  final charges = <(int, double, int)>[];
  final archived = <int>[];
  final assigned = <(int, List<int>)>[];
  final removed = <int>[];

  /// Someone else's charge, applied just before the next change.
  double? meanwhile;
  Failure? archiveFailure;
  Failure? loadFailure;

  ShippingMethod _byId(int id) =>
      methods.firstWhere((m) => m.shippingMethodId == id);

  @override
  Future<Result<List<ShippingMethod>>> getMethods({
    bool includeArchived = false,
  }) async => Ok([
    for (final m in methods)
      if (includeArchived || !m.archived) m,
  ]);

  @override
  Future<Result<ShippingMethod>> getMethod(int id) async => Ok(_byId(id));

  @override
  Future<Result<ShippingMethod>> createMethod(
    ShippingMethodInput input,
    double charge,
  ) async {
    created.add((input, charge));
    final m = _method(9, input.name, charge: charge, districts: 0);
    methods = [...methods, m];
    return Ok(m);
  }

  @override
  Future<Result<ShippingMethod>> updateMethod(
    int id,
    ShippingMethodInput input,
  ) async {
    updated.add((id, input));
    return Ok(_byId(id));
  }

  @override
  Future<Result<ShippingMethod>> setActive(int id, bool active) async {
    statuses.add((id, active));
    return Ok(_byId(id));
  }

  @override
  Future<Result<void>> changeCharge(
    int id,
    double charge, {
    required int expectedPriceVersion,
  }) async {
    final other = meanwhile;
    if (other != null) {
      meanwhile = null;
      methods = [
        for (final m in methods)
          m.shippingMethodId == id
              ? _method(id, m.name, charge: other, version: 2)
              : m,
      ];
      return const Err(ConflictFailure('The shipping charge has changed'));
    }
    charges.add((id, charge, expectedPriceVersion));
    return const Ok(null);
  }

  @override
  Future<Result<List<PriceChange>>> getPriceHistory(int id) async => const Ok([
    PriceChange(
      priceVersion: 2,
      previousCharge: 70,
      charge: 80,
      changedByCustomerId: 2,
      createdAt: null,
    ),
    PriceChange(
      priceVersion: 1,
      previousCharge: null,
      charge: 70,
      changedByCustomerId: null,
      createdAt: null,
    ),
  ]);

  @override
  Future<Result<void>> archiveMethod(int id) async {
    if (archiveFailure != null) return Err(archiveFailure!);
    archived.add(id);
    return const Ok(null);
  }

  @override
  Future<Result<List<ShippingDistrict>>> getDistricts({
    bool unmappedOnly = false,
  }) async => loadFailure != null
      ? Err(loadFailure!)
      : Ok([
          for (final d in districts)
            if (!unmappedOnly || !d.mapped) d,
        ]);

  @override
  Future<Result<void>> assignDistricts(
    int methodId,
    List<int> districtIds,
  ) async {
    assigned.add((methodId, districtIds));
    return const Ok(null);
  }

  @override
  Future<Result<void>> removeDistrict(int districtId) async {
    removed.add(districtId);
    return const Ok(null);
  }
}

Future<void> _pump(WidgetTester t, _Repo repo, String at) async {
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: UnmappedDistrictsCard()),
      ),
      GoRoute(
        path: '/shipping',
        builder: (_, _) => const Scaffold(body: ShippingScreen()),
      ),
      GoRoute(
        path: '/shipping/districts',
        builder: (_, s) => ShippingDistrictsScreen(
          unmappedOnly: s.uri.queryParameters['unmapped'] == 'true',
        ),
      ),
      GoRoute(
        path: '/shipping/:id',
        builder: (_, s) =>
            ShippingMethodScreen(methodId: int.parse(s.pathParameters['id']!)),
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [shippingRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.tap(f);
  await t.pumpAndSettle();
}

Finder _button(String label) => find.widgetWithText(FilledButton, label);

void main() {
  test('validateCharge', () {
    expect(validateCharge(''), 'Required');
    expect(validateCharge('abc'), 'Enter a number');
    expect(validateCharge('NaN'), 'Enter a number');
    expect(validateCharge('-1'), 'Not below 0');
    expect(validateCharge('1000001'), 'Not above 1,000,000');
    expect(validateCharge('1.234'), 'At most 2 decimals');
    expect(validateCharge('0'), isNull);
    expect(validateCharge('150.50'), isNull);
  });

  test('remote data source sends the documented requests', () async {
    final method = {
      'shippingMethodId': 1,
      'name': 'Inside Dhaka',
      'description': null,
      'displayOrder': 0,
      'active': true,
      'charge': 90,
      'priceVersion': 2,
      'districtCount': 1,
      'archived': false,
      'archivedAt': null,
    };
    final a = _Adapter(
      (o) => switch ((o.method, o.path)) {
        ('GET', '/admin/shipping/methods') => [method],
        ('GET', _) => <Object>[],
        ('DELETE', _) => null,
        _ => method,
      },
    );
    final s = ShippingRemoteDataSource(
      Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a,
    );
    const input = ShippingMethodInput(name: ' Express ', displayOrder: 3);
    final list = await s.getMethods(includeArchived: true);
    await s.createMethod(input, 200);
    await s.updateMethod(1, input);
    await s.setActive(1, false);
    await s.changeCharge(1, 90, expectedPriceVersion: 1);
    await s.getPriceHistory(1);
    await s.assignDistricts(1, [19, 20]);
    await s.getDistricts(unmappedOnly: true);
    await s.removeDistrict(19);
    await s.archiveMethod(1);

    expect(list.single.charge, 90);
    expect(list.single.priceVersion, 2);
    expect(a.requests.map((r) => '${r.method} ${r.path}'), [
      'GET /admin/shipping/methods',
      'POST /admin/shipping/methods',
      'PUT /admin/shipping/methods/1',
      'PATCH /admin/shipping/methods/1/status',
      'PUT /admin/shipping/methods/1/charge',
      'GET /admin/shipping/methods/1/price-history',
      'PUT /admin/shipping/methods/1/districts',
      'GET /admin/shipping/districts',
      'DELETE /admin/shipping/districts/19',
      'DELETE /admin/shipping/methods/1',
    ]);
    expect(a.requests[0].queryParameters, {'includeArchived': true});
    const whole = {
      'name': 'Express',
      'description': null,
      'displayOrder': 3,
      'active': true,
    };
    expect(a.requests[1].data, {...whole, 'charge': 200.0});
    // Editing sends all four fields and never the charge.
    expect(a.requests[2].data, whole);
    expect(a.requests[3].data, {'active': false});
    expect(a.requests[4].data, {'charge': 90.0, 'expectedPriceVersion': 1});
    expect(a.requests[6].data, {
      'districtIds': [19, 20],
    });
    expect(a.requests[7].queryParameters, {'unmapped': true});
  });

  test('more than 500 districts go in several calls', () async {
    final repo = _Repo();
    await AssignDistrictsUseCase(repo)(
      AssignDistrictsParams(1, [for (var i = 1; i <= 1201; i++) i]),
    );
    expect(repo.assigned.map((a) => a.$2.length), [500, 500, 201]);
  });

  testWidgets('lists charges and shows archived on demand', (t) async {
    await _pump(t, _Repo(), '/shipping');
    expect(find.text('৳80 · 1 district'), findsOneWidget);
    expect(find.text('Old'), findsNothing);
    await _tap(t, find.text('Show archived'));
    expect(find.text('Old'), findsOneWidget);
    expect(find.text('Archived'), findsOneWidget);
  });

  testWidgets('warns before turning off a method with districts', (t) async {
    final repo = _Repo();
    await _pump(t, repo, '/shipping');
    await _tap(t, find.byType(Switch).first);
    expect(find.textContaining('will not be able to check out'), findsOne);
    expect(repo.statuses, isEmpty);
    await _tap(t, _button('Deactivate'));
    expect(repo.statuses, [(1, false)]);
  });

  testWidgets('a new method needs a charge', (t) async {
    final repo = _Repo();
    await _pump(t, repo, '/shipping');
    await _tap(t, find.text('Add method'));
    await t.enterText(find.widgetWithText(AppTextField, 'Name *'), 'Express');
    await _tap(t, _button('Save'));
    expect(repo.created, isEmpty);
    await t.enterText(find.widgetWithText(AppTextField, 'Charge *'), '200');
    await _tap(t, _button('Save'));
    expect(repo.created.single.$1.name, 'Express');
    expect(repo.created.single.$2, 200);
    expect(find.text('Price history'), findsOneWidget);
  });

  testWidgets('editing has no charge field', (t) async {
    final repo = _Repo();
    await _pump(t, repo, '/shipping/1');
    await _tap(t, find.byTooltip('Edit'));
    expect(find.widgetWithText(AppTextField, 'Charge *'), findsNothing);
    await _tap(t, _button('Save'));
    expect(repo.updated.single.$1, 1);
    expect(repo.updated.single.$2.active, isTrue);
  });

  testWidgets('shows price history', (t) async {
    await _pump(t, _Repo(), '/shipping/1');
    expect(find.text('৳70 → ৳80'), findsOneWidget);
    expect(find.text('Started at ৳70'), findsOneWidget);
    expect(find.textContaining('Administrator #2'), findsOneWidget);
  });

  testWidgets('a charge changed meanwhile is reloaded, not overwritten', (
    t,
  ) async {
    final repo = _Repo()..meanwhile = 95;
    await _pump(t, repo, '/shipping/1');
    await _tap(t, find.text('Change charge'));
    final field = find.widgetWithText(AppTextField, 'New charge *');
    await t.enterText(field, '90');
    await _tap(t, _button('Save'));
    expect(repo.charges, isEmpty);
    expect(find.text('The shipping charge has changed'), findsOneWidget);
    expect(find.textContaining('Now ৳95 (version 2)'), findsOneWidget);
    await _tap(t, _button('Save'));
    expect(repo.charges, [(1, 90.0, 2)]);
  });

  testWidgets('a refused archive shows why', (t) async {
    final repo = _Repo()
      ..archiveFailure = const ConflictFailure(
        'The shipping method still has districts',
        ['Remove its 1 district(s) before archiving Inside Dhaka'],
      );
    await _pump(t, repo, '/shipping/1');
    await _tap(t, find.byTooltip('Archive'));
    await _tap(t, _button('Archive'));
    expect(find.textContaining('Remove its 1 district(s)'), findsOneWidget);
  });

  testWidgets('moving a district to another method asks first', (t) async {
    final repo = _Repo();
    await _pump(t, repo, '/shipping/districts');
    expect(find.text('Bhola (hidden)'), findsOneWidget);
    await _tap(t, find.text('Select all 3'));
    await _tap(t, _button('Assign'));
    await _tap(t, find.widgetWithText(ListTile, 'Outside Dhaka'));
    expect(find.text('Move 1 district?'), findsOneWidget);
    expect(repo.assigned, isEmpty);
    await _tap(t, _button('Move'));
    expect(repo.assigned.single.$1, 2);
    expect(repo.assigned.single.$2, [14, 19, 20]);
  });

  testWidgets('removes the method only from districts that have one', (
    t,
  ) async {
    final repo = _Repo();
    await _pump(t, repo, '/shipping/districts');
    await _tap(t, find.text('Select all 3'));
    await _tap(t, find.text('Remove'));
    await _tap(t, _button('Remove'));
    expect(repo.removed, [14]);
  });

  testWidgets('districts that cannot be read leave the home screen alone', (
    t,
  ) async {
    final repo = _Repo()..loadFailure = const NetworkFailure();
    await _pump(t, repo, '/home');
    expect(t.takeException(), isNull);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('home warns about published districts without a method', (
    t,
  ) async {
    await _pump(t, _Repo(), '/home');
    // Bhola is unpublished, so only Gazipur counts.
    await _tap(t, find.text('1 district without a shipping method'));
    expect(find.text('Gazipur'), findsOneWidget);
    expect(find.text('Dhaka'), findsNothing);
  });
}
