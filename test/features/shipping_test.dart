import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/city.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_summary.dart';
import 'package:rs_sta_admin_app/features/directory/presentation/providers/directory_providers.dart';
import 'package:rs_sta_admin_app/features/shipping/data/datasources/shipping_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/shipping/domain/entities/shipping_method.dart';
import 'package:rs_sta_admin_app/features/shipping/domain/entities/shipping_rate.dart';
import 'package:rs_sta_admin_app/features/shipping/domain/repositories/shipping_repository.dart';
import 'package:rs_sta_admin_app/features/shipping/domain/usecases/shipping_use_cases.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/providers/shipping_providers.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/screens/shipping_charges_screen.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/screens/shipping_screen.dart';
import 'package:rs_sta_admin_app/features/shipping/presentation/widgets/charge_dialog.dart';

ShippingRate _rate(int id, double rate, {int? district, int? city}) =>
    ShippingRate(
      shippingRateId: id,
      shippingMethodId: 1,
      districtId: district,
      cityId: city,
      rate: rate,
    );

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
        jsonEncode({
          'success': true,
          'message': 'ok',
          'data': answer(options),
          'timestamp': '2026-12-08T10:00:00.000Z',
        }),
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

ShippingRemoteDataSource _source(_Adapter a) => ShippingRemoteDataSource(
  Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a,
);

Map<String, dynamic> _rateJson(int id, {int? district, int? city}) => {
  'shippingRateId': id,
  'shippingMethodId': 1,
  'districtId': district,
  'cityId': city,
  'rate': 150,
  'createdAt': null,
};

class _Repo implements ShippingRepository {
  _Repo(this.rates);
  List<ShippingRate> rates;
  final methods = <ShippingMethod>[
    const ShippingMethod(
      shippingMethodId: 1,
      name: 'Standard delivery',
      description: '2 to 4 days',
      displayOrder: 0,
      active: true,
    ),
  ];
  final bulk = <(List<int>, double, bool)>[];
  final saved = <(int?, int?, int?, double)>[];
  final deleted = <int>[];
  final savedMethods = <(int?, ShippingMethodInput)>[];
  Failure? bulkFailure;

  @override
  Future<Result<List<ShippingMethod>>> getMethods() async => Ok(methods);

  @override
  Future<Result<ShippingMethod>> saveMethod(
    int? id,
    ShippingMethodInput input,
  ) async {
    savedMethods.add((id, input));
    final m = ShippingMethod(
      shippingMethodId: id ?? 2,
      name: input.name,
      description: input.description,
      displayOrder: input.displayOrder,
      active: input.active,
    );
    methods.add(m);
    return Ok(m);
  }

  @override
  Future<Result<void>> deleteMethod(int id) async => const Ok(null);

  @override
  Future<Result<List<ShippingRate>>> getRates(int methodId) async => Ok(rates);

  @override
  Future<Result<ShippingRate>> saveRate({
    int? rateId,
    required int methodId,
    required int? districtId,
    required int? cityId,
    required double rate,
  }) async {
    saved.add((rateId, districtId, cityId, rate));
    final r = _rate(rateId ?? 99, rate, district: districtId, city: cityId);
    rates = [
      for (final x in rates)
        if (x.shippingRateId != rateId) x,
      r,
    ];
    return Ok(r);
  }

  @override
  Future<Result<void>> deleteRate(int rateId) async {
    deleted.add(rateId);
    rates = [
      for (final x in rates)
        if (x.shippingRateId != rateId) x,
    ];
    return const Ok(null);
  }

  @override
  Future<Result<DistrictRatesResult>> setDistrictRates({
    required int methodId,
    required List<int> districtIds,
    required double rate,
    required bool removeAreaRates,
  }) async {
    if (bulkFailure != null) return Err(bulkFailure!);
    bulk.add((districtIds, rate, removeAreaRates));
    return Ok(
      DistrictRatesResult(
        rates: [for (final d in districtIds) _rate(d, rate, district: d)],
        removedAreaRates: removeAreaRates ? 1 : 0,
      ),
    );
  }
}

const _districts = [
  DistrictSummary(
    districtId: 10,
    name: 'Bogura',
    published: true,
    displayOrder: 0,
    cityCount: 1,
  ),
  DistrictSummary(
    districtId: 14,
    name: 'Dhaka',
    published: true,
    displayOrder: 1,
    cityCount: 1,
  ),
  DistrictSummary(
    districtId: 20,
    name: 'Rajshahi',
    published: true,
    displayOrder: 2,
    cityCount: 0,
  ),
];

Future<void> _pump(WidgetTester t, _Repo repo, {String at = '/shipping/1'}) {
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: '/shipping',
        builder: (_, _) => const Scaffold(body: ShippingScreen()),
      ),
      GoRoute(
        path: '/shipping/:id',
        builder: (_, s) =>
            ShippingChargesScreen(methodId: int.parse(s.pathParameters['id']!)),
      ),
    ],
  );
  return t.pumpWidget(
    ProviderScope(
      overrides: [
        shippingRepositoryProvider.overrideWithValue(repo),
        publishedDistrictsProvider.overrideWith((ref) async => _districts),
        publishedCitiesProvider.overrideWith(
          (ref, id) async => id == 14
              ? const [
                  City(
                    cityId: 6,
                    districtId: 14,
                    name: 'Mirpur',
                    published: true,
                    displayOrder: 0,
                  ),
                ]
              : const <City>[],
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

void main() {
  group('ChargeTable', () {
    final t = ChargeTable([
      _rate(1, 150),
      _rate(2, 80, district: 14),
      _rate(3, 60, district: 14, city: 6),
    ]);

    test('area beats district beats default', () {
      expect(t.effective(14, 6).source, ChargeSource.area);
      expect(t.effective(14, 6).rate, 60);
      expect(t.effective(14, 7).source, ChargeSource.district);
      expect(t.effective(14).rate, 80);
      expect(t.effective(10).source, ChargeSource.defaultRate);
      expect(t.effective(10).rate, 150);
      expect(t.areaRateCount(14), 1);
      expect(t.areaRateCount(10), 0);
    });

    test('no charge at all means not delivered', () {
      final none = ChargeTable([_rate(2, 80, district: 14)]);
      expect(none.effective(10).source, ChargeSource.none);
      expect(none.effective(10).rate, isNull);
    });
  });

  test('validateCharge', () {
    expect(validateCharge(''), 'Required');
    expect(validateCharge('abc'), 'Enter a number');
    expect(validateCharge('-1'), 'Not below 0');
    expect(validateCharge('1000001'), 'Not above 1,000,000');
    expect(validateCharge('1.234'), 'At most 2 decimals');
    expect(validateCharge('0'), isNull);
    expect(validateCharge('150.50'), isNull);
  });

  group('remote data source', () {
    test('bulk district charge sends the documented body', () async {
      final a = _Adapter(
        (_) => {
          'rates': [_rateJson(5, district: 10)],
          'removedAreaRates': 2,
        },
      );
      final r = await _source(a).setDistrictRates(
        methodId: 1,
        districtIds: [10, 11],
        rate: 150,
        removeAreaRates: true,
      );
      final req = a.requests.single;
      expect(req.method, 'PUT');
      expect(req.path, '/admin/shipping/rates/districts');
      expect(req.data, {
        'shippingMethodId': 1,
        'districtIds': [10, 11],
        'rate': 150.0,
        'removeAreaRates': true,
      });
      expect(r.removedAreaRates, 2);
      expect(r.rates.single.districtId, 10);
    });

    test('single charges: POST new, PUT existing, DELETE', () async {
      final a = _Adapter(
        (o) => o.method == 'DELETE' ? null : _rateJson(7, district: 14),
      );
      final s = _source(a);
      await s.saveRate(methodId: 1, districtId: null, cityId: 6, rate: 60);
      await s.saveRate(
        rateId: 7,
        methodId: 1,
        districtId: 14,
        cityId: 6,
        rate: 60,
      );
      await s.deleteRate(7);
      expect(a.requests.map((r) => '${r.method} ${r.path}'), [
        'POST /admin/shipping/rates',
        'PUT /admin/shipping/rates/7',
        'DELETE /admin/shipping/rates/7',
      ]);
      // The default charge never carries an area.
      expect(a.requests.first.data, {
        'shippingMethodId': 1,
        'districtId': null,
        'cityId': null,
        'rate': 60.0,
      });
    });

    test('reads every page of charges', () async {
      final a = _Adapter((o) {
        final page = o.queryParameters['pageNumber'] as int;
        return {
          'items': [_rateJson(page, district: page)],
          'pageNumber': page,
          'pageSize': 100,
          'totalCount': 2,
          'totalPages': 2,
        };
      });
      final rates = await _source(a).getAllRates(1);
      expect(rates.map((r) => r.shippingRateId), [1, 2]);
      expect(a.requests.first.queryParameters['shippingMethodId'], 1);
      expect(a.requests.first.queryParameters['pageSize'], 100);
    });
  });

  test('more than 500 districts go in several calls', () async {
    final repo = _Repo([]);
    final r = await SetDistrictChargesUseCase(repo)(
      SetDistrictChargesParams(
        methodId: 1,
        districtIds: [for (var i = 1; i <= 1201; i++) i],
        rate: 50,
      ),
    );
    expect(repo.bulk.map((b) => b.$1.length), [500, 500, 201]);
    expect((r as Ok<DistrictRatesResult>).value.rates, hasLength(1201));
  });

  testWidgets('shows default, district and area charges', (t) async {
    await _pump(
      t,
      _Repo([
        _rate(1, 150),
        _rate(2, 80, district: 14),
        _rate(3, 60, district: 14, city: 6),
      ]),
    );
    await t.pumpAndSettle();
    expect(find.text('Standard delivery'), findsOneWidget);
    expect(find.text('৳150'), findsOneWidget); // default card
    expect(find.text('৳80'), findsOneWidget); // Dhaka
    expect(find.text('৳150 (default)'), findsNWidgets(2)); // Bogura, Rajshahi
    expect(find.text('1 area has own charge'), findsOneWidget);
  });

  testWidgets('without a default, districts with no charge are not delivered', (
    t,
  ) async {
    await _pump(t, _Repo([_rate(2, 80, district: 14)]));
    await t.pumpAndSettle();
    expect(find.text('Not set'), findsOneWidget);
    expect(find.text('Not delivered'), findsNWidgets(2));
  });

  testWidgets('sets one charge for the selected districts', (t) async {
    final repo = _Repo([_rate(1, 150)]);
    await _pump(t, repo);
    await t.pumpAndSettle();
    await t.tap(find.text('Select all 3'));
    await t.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    // Untick Rajshahi.
    await t.scrollUntilVisible(
      find.text('Rajshahi'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(
      find.descendant(
        of: find.widgetWithText(Card, 'Rajshahi'),
        matching: find.byType(Checkbox),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    await t.tap(find.text('Set charge'));
    await t.pumpAndSettle();
    expect(find.text('Charge for 2 districts'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), '120');
    await t.tap(find.text('Also replace area charges'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    final (ids, rate, replaceAreas) = repo.bulk.single;
    expect(ids, [10, 14]);
    expect(rate, 120);
    expect(replaceAreas, isTrue);
    expect(find.textContaining('৳120 set for 2 districts'), findsOneWidget);
    expect(find.text('2 selected'), findsNothing);
  });

  testWidgets('a refused bulk charge shows the server reasons', (t) async {
    final repo = _Repo([])
      ..bulkFailure = const ValidationFailure('Invalid request', [
        'District 10 is not published',
      ]);
    await _pump(t, repo);
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.widgetWithText(Card, 'Bogura'),
        matching: find.byType(Checkbox),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Set charge'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '90');
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('not published'), findsOneWidget);
  });

  testWidgets('remove charge deletes only districts that have one', (t) async {
    final repo = _Repo([_rate(1, 150), _rate(2, 80, district: 14)]);
    await _pump(t, repo);
    await t.pumpAndSettle();
    await t.tap(find.text('Select all 3'));
    await t.pumpAndSettle();
    await t.tap(find.text('Remove charge'));
    await t.pumpAndSettle();
    expect(find.text('Remove 1 district charge?'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Remove'));
    await t.pumpAndSettle();
    expect(repo.deleted, [2]);
  });

  testWidgets('sets the default charge', (t) async {
    final repo = _Repo([]);
    await _pump(t, repo);
    await t.pumpAndSettle();
    await t.tap(find.text('Set default'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '150');
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(repo.saved.single, (null, null, null, 150.0));
    expect(find.text('৳150'), findsOneWidget);
  });

  testWidgets('gives an area its own charge, then changes it', (t) async {
    final repo = _Repo([_rate(2, 80, district: 14)]);
    await _pump(t, repo);
    await t.pumpAndSettle();
    await t.tap(find.text('Dhaka'));
    await t.pumpAndSettle();
    expect(find.text('Mirpur'), findsOneWidget);
    expect(find.text('District charge'), findsOneWidget);
    await t.tap(find.text('Mirpur'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '60');
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(repo.saved.last, (null, 14, 6, 60.0));
    expect(find.text('Own charge'), findsWidgets);
    // Changing it now replaces the existing charge.
    await t.tap(find.text('Mirpur'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '70');
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(repo.saved.last, (99, 14, 6, 70.0));
  });

  testWidgets('adds a method and opens its charges', (t) async {
    final repo = _Repo([]);
    await _pump(t, repo, at: '/shipping');
    await t.pumpAndSettle();
    expect(find.text('Standard delivery'), findsOneWidget);
    await t.tap(find.text('Add method'));
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextFormField, 'Name *'),
      'Home delivery',
    );
    await t.tap(find.widgetWithText(FilledButton, 'Save'));
    await t.pumpAndSettle();
    expect(repo.savedMethods.single.$1, isNull);
    expect(repo.savedMethods.single.$2.name, 'Home delivery');
    expect(find.text('Default charge'), findsOneWidget);
  });
}
