import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/coupons/data/datasources/coupons_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/coupons/domain/entities/coupon.dart';
import 'package:rs_sta_admin_app/features/coupons/domain/repositories/coupons_repository.dart';
import 'package:rs_sta_admin_app/features/coupons/presentation/providers/coupons_providers.dart';
import 'package:rs_sta_admin_app/features/coupons/presentation/screens/coupon_details_screen.dart';
import 'package:rs_sta_admin_app/features/coupons/presentation/screens/coupon_form_screen.dart';
import 'package:rs_sta_admin_app/features/coupons/presentation/screens/coupon_statistics_screen.dart';
import 'package:rs_sta_admin_app/features/coupons/presentation/screens/coupons_screen.dart';

/// Records every request and answers from [answer] (status 200 by default).
class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer, {this.status = 200, this.body});
  final Object? Function(RequestOptions o) answer;
  final int status;
  final Object? body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final json =
        body ?? {'success': true, 'message': 'ok', 'data': answer(options)};
    return ResponseBody.fromBytes(
      utf8.encode(jsonEncode(json)),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _json({
  String id = 'c1',
  String code = 'EID25',
  String status = 'ACTIVE',
  String type = 'PERCENTAGE',
  String value = '10.00',
  int usage = 3,
  int? total = 100,
}) => {
  'id': id,
  'code': code,
  'name': 'Eid offer',
  'description': 'Ten percent off',
  'discountType': type,
  'discountValue': value,
  'minimumOrderAmount': '500.00',
  'maximumDiscountAmount': '200.00',
  'startsAt': null,
  'expiresAt': '2099-01-01T00:00:00.000Z',
  'totalUsageLimit': total,
  'perCustomerUsageLimit': 1,
  'firstOrderOnly': false,
  'applicabilityScope': 'SPECIFIC_PRODUCTS',
  'status': status,
  'isPublic': true,
  'usageCount': usage,
  'products': [
    {'id': 7, 'name': 'Blue pen'},
  ],
  'categories': <Object>[],
  'customers': <Object>[],
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
  'archivedAt': null,
};

Coupon _coupon({
  String status = 'ACTIVE',
  int usage = 3,
  int? total = 100,
  String id = 'c1',
  String code = 'EID25',
}) => couponFromJson(
  _json(status: status, usage: usage, total: total, id: id, code: code),
);

CouponStatistics _stats() => const CouponStatistics(
  reserved: 2,
  redeemed: 5,
  released: 1,
  expired: 1,
  usageCount: 7,
  totalUsageLimit: 100,
  remainingUses: 93,
  customerCount: 4,
  redeemedDiscountTotal: '450.00',
  redeemedShippingDiscountTotal: '0.00',
  reservedDiscountTotal: '90.00',
  reservedShippingDiscountTotal: '0.00',
);

Paged<T> _page<T>(List<T> items) => Paged(
  items: items,
  pageNumber: 1,
  pageSize: 20,
  totalCount: items.length,
  totalPages: 1,
);

class _Repo implements CouponsRepository {
  var coupons = [_coupon(), _coupon(id: 'c2', code: 'DRAFT1', status: 'DRAFT')];
  var stats = _stats();
  Failure? listFailure;
  Failure? createFailure;

  final lists = <ListParams>[];
  final created = <CouponDraft>[];
  final updated = <(String, Map<String, dynamic>)>[];
  final statuses = <(String, String)>[];
  final archived = <String>[];

  Coupon _byId(String id) => coupons.firstWhere((c) => c.id == id);

  @override
  Future<Result<Paged<Coupon>>> list(ListParams params) async {
    lists.add(params);
    if (listFailure != null) return Err(listFailure!);
    return Ok(_page(coupons));
  }

  @override
  Future<Result<Coupon>> get(String id) async => Ok(_byId(id));

  @override
  Future<Result<Coupon>> create(CouponDraft draft) async {
    created.add(draft);
    if (createFailure != null) return Err(createFailure!);
    return Ok(_coupon(id: 'new', code: draft.code));
  }

  @override
  Future<Result<Coupon>> update(String id, Map<String, dynamic> changes) async {
    updated.add((id, changes));
    return Ok(_byId(id));
  }

  @override
  Future<Result<Coupon>> setStatus(String id, String status) async {
    statuses.add((id, status));
    return Ok(_byId(id));
  }

  @override
  Future<Result<Coupon>> archive(String id) async {
    archived.add(id);
    return Ok(_byId(id));
  }

  @override
  Future<Result<CouponStatistics>> statistics(String id) async => Ok(stats);

  @override
  Future<Result<Paged<CouponRedemption>>> redemptions(
    String id,
    ListParams params,
  ) async => Ok(
    _page([
      CouponRedemption(
        id: 'r1',
        orderId: 11,
        orderNumber: 'RS-000011',
        customerName: 'Jane Doe',
        status: 'REDEEMED',
        discountAmount: '50.00',
        shippingDiscountAmount: '0.00',
        reservedAt: DateTime.utc(2026, 12, 2),
      ),
    ]),
  );
}

Future<void> _pump(WidgetTester t, _Repo repo, String at) async {
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: '/coupons',
        builder: (_, _) => const CouponsScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const CouponFormScreen()),
          GoRoute(
            path: ':id',
            builder: (_, s) =>
                CouponDetailsScreen(couponId: s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, s) => CouponFormScreen(id: s.pathParameters['id']),
              ),
              GoRoute(
                path: 'statistics',
                builder: (_, s) =>
                    CouponStatisticsScreen(couponId: s.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [couponsRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('models', () {
    test('a coupon is read as the API sends it, money kept as text', () {
      final c = _coupon();
      expect(c.discountType, DiscountType.percentage);
      expect(c.discountValue, '10.00');
      expect(c.discountLabel, '10%');
      expect(c.usageLabel, '3 / 100');
      expect(c.applicabilityScope, CouponScope.products);
      expect(c.products.single.name, 'Blue pen');
      expect(c.expired, isFalse);
      expect(_coupon(total: null).usageLabel, '3 / unlimited');
      expect(_coupon(status: 'ARCHIVED').archived, isTrue);
    });

    test('a new coupon is sent whole, with money as strings', () {
      final body = CouponDraft(
        code: 'SAVE5',
        name: 'Save',
        discountType: DiscountType.fixedAmount,
        discountValue: '50',
        minimumOrderAmount: '300',
        expiresAt: DateTime.utc(2027, 1, 1),
        applicabilityScope: CouponScope.products,
        productIds: const [7],
        categoryIds: const [9],
        status: CouponStatus.active,
      ).toCreateJson();
      expect(body['discountValue'], '50');
      expect(body['minimumOrderAmount'], '300');
      expect(body['expiresAt'], '2027-01-01T00:00:00.000Z');
      expect(body['productIds'], [7]);
      // A list that does not belong to the scope is not sent.
      expect(body['categoryIds'], <int>[]);
      expect(body['customerEligibility'], 'ALL_CUSTOMERS');
      expect(body['status'], 'ACTIVE');
      expect(body.containsKey('maximumDiscountAmount'), isFalse);
    });

    test('a free delivery coupon sends no discount value', () {
      final body = const CouponDraft(
        code: 'FREESHIP',
        name: 'Free',
        discountType: DiscountType.freeShipping,
        discountValue: '10',
      ).toCreateJson();
      expect(body.containsKey('discountValue'), isFalse);
    });

    test('editing sends only what changed', () {
      final old = _coupon();
      CouponDraft same() => CouponDraft(
        code: old.code,
        name: old.name,
        description: old.description,
        discountType: old.discountType,
        discountValue: '10',
        minimumOrderAmount: '500',
        maximumDiscountAmount: '200',
        expiresAt: old.expiresAt,
        totalUsageLimit: old.totalUsageLimit,
        perCustomerUsageLimit: old.perCustomerUsageLimit,
        firstOrderOnly: old.firstOrderOnly,
        applicabilityScope: old.applicabilityScope,
        productIds: const [7],
        isPublic: old.isPublic,
      );
      // 10 and 10.00 are the same amount.
      expect(same().changesFrom(old), isEmpty);

      final changed = CouponDraft(
        code: old.code,
        name: 'Renamed',
        description: old.description,
        discountType: old.discountType,
        discountValue: '15',
        minimumOrderAmount: '500',
        maximumDiscountAmount: '200',
        expiresAt: old.expiresAt,
        totalUsageLimit: null,
        perCustomerUsageLimit: old.perCustomerUsageLimit,
        applicabilityScope: old.applicabilityScope,
        productIds: const [7],
        isPublic: old.isPublic,
      ).changesFrom(old);
      expect(changed, {
        'name': 'Renamed',
        'discountValue': '15',
        // Emptying a limit sends null so the server clears it.
        'totalUsageLimit': null,
      });
    });

    test('opening a restricted coupon to everyone says so', () {
      final old = couponFromJson({
        ..._json(),
        'customers': [
          {'id': 5, 'name': 'Jane'},
        ],
      });
      final body = CouponDraft(
        code: old.code,
        name: old.name,
        description: old.description,
        discountType: old.discountType,
        discountValue: '10',
        minimumOrderAmount: '500',
        maximumDiscountAmount: '200',
        expiresAt: old.expiresAt,
        totalUsageLimit: old.totalUsageLimit,
        perCustomerUsageLimit: old.perCustomerUsageLimit,
        applicabilityScope: old.applicabilityScope,
        productIds: const [7],
        isPublic: old.isPublic,
      ).changesFrom(old);
      expect(body, {'customerEligibility': 'ALL_CUSTOMERS', 'customerIds': []});
    });

    test('a coupon is used once any reservation exists', () {
      expect(_stats().everUsed, isTrue);
      expect(
        const CouponStatistics(
          reserved: 0,
          redeemed: 0,
          released: 0,
          expired: 0,
          usageCount: 0,
          customerCount: 0,
          redeemedDiscountTotal: '0',
          redeemedShippingDiscountTotal: '0',
          reservedDiscountTotal: '0',
          reservedShippingDiscountTotal: '0',
        ).everUsed,
        isFalse,
      );
    });
  });

  group('remote data source', () {
    test('sends the documented requests', () async {
      final a = _Adapter(
        (o) => switch ((o.method, o.path)) {
          ('GET', '/admin/coupons') => {
            'items': [_json()],
            'totalCount': 1,
          },
          ('GET', '/admin/coupons/c1/redemptions') => {
            'items': <Object>[],
            'totalCount': 0,
          },
          ('GET', '/admin/coupons/c1/statistics') => {
            'reserved': 1,
            'redeemed': 2,
            'released': 0,
            'expired': 0,
            'usageCount': 3,
            'totalUsageLimit': 10,
            'remainingUses': 7,
            'customerCount': 2,
            'redeemedDiscountTotal': '40.00',
            'redeemedShippingDiscountTotal': '0.00',
            'reservedDiscountTotal': '20.00',
            'reservedShippingDiscountTotal': '0.00',
          },
          _ => _json(),
        },
      );
      final s = CouponsRemoteDataSource(
        Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a,
      );
      final page = await s.list(
        const ListParams(
          query: ' eid ',
          extra: {'status': 'ACTIVE', 'validity': 'EXPIRED'},
        ),
      );
      await s.get('c1');
      await s.create(
        const CouponDraft(
          code: 'NEW10',
          name: 'New',
          discountType: DiscountType.percentage,
          discountValue: '10',
        ),
      );
      await s.update('c1', {'name': 'x'});
      await s.setStatus('c1', 'INACTIVE');
      await s.archive('c1');
      final stats = await s.statistics('c1');
      await s.redemptions('c1', const ListParams(page: 2, pageSize: 10));

      expect(page.items.single.code, 'EID25');
      expect(stats.remainingUses, 7);
      expect(a.requests.map((r) => '${r.method} ${r.path}'), [
        'GET /admin/coupons',
        'GET /admin/coupons/c1',
        'POST /admin/coupons',
        'PATCH /admin/coupons/c1',
        'PATCH /admin/coupons/c1/status',
        'DELETE /admin/coupons/c1',
        'GET /admin/coupons/c1/statistics',
        'GET /admin/coupons/c1/redemptions',
      ]);
      expect(a.requests[0].queryParameters, {
        'pageNumber': 1,
        'pageSize': 20,
        'search': 'eid',
        'status': 'ACTIVE',
        'validity': 'EXPIRED',
      });
      expect(a.requests[4].data, {'status': 'INACTIVE'});
      expect(a.requests[7].queryParameters['pageNumber'], 2);
    });

    test('a 422 is a form problem listing every reason', () async {
      final a = _Adapter(
        (_) => null,
        status: 422,
        body: {
          'success': false,
          'message': 'The coupon settings contradict each other',
          'statusCode': 422,
          'code': 'COUPON_INVALID',
          'errors': [
            'expiresAt must be after startsAt',
            'productIds needs one',
          ],
        },
      );
      final s = CouponsRemoteDataSource(
        Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a,
      );
      await expectLater(
        s.update('c1', {'name': 'x'}),
        throwsA(
          isA<ValidationFailure>().having((f) => f.details, 'details', [
            'expiresAt must be after startsAt',
            'productIds needs one',
          ]),
        ),
      );
    });
  });

  group('list screen', () {
    testWidgets('shows the coupons with status, discount and usage', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/coupons');
      expect(find.textContaining('EID25'), findsWidgets);
      expect(find.textContaining('DRAFT1'), findsWidgets);
      expect(find.textContaining('3 / 100'), findsWidgets);
      expect(find.text('New coupon'), findsOneWidget);
    });

    testWidgets('an empty list says so', (t) async {
      final repo = _Repo()..coupons = [];
      await _pump(t, repo, '/coupons');
      expect(find.text('No coupons found'), findsOneWidget);
    });

    testWidgets('a failed load shows the error and retries', (t) async {
      final repo = _Repo()..listFailure = const NetworkFailure();
      await _pump(t, repo, '/coupons');
      expect(find.textContaining('No connection'), findsWidgets);
      repo.listFailure = null;
      await t.tap(find.text('Retry').first);
      await t.pumpAndSettle();
      expect(find.textContaining('EID25'), findsWidgets);
    });

    testWidgets('searching asks the server with the text', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/coupons');
      await t.enterText(find.byType(TextField).first, 'eid');
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(repo.lists.last.query, 'eid');
    });
  });

  group('details screen', () {
    testWidgets('shows the configuration, eligibility and history', (t) async {
      await _pump(t, _Repo(), '/coupons/c1');
      expect(find.text('Eid offer'), findsOneWidget);
      expect(find.text('10%'), findsWidgets);
      expect(find.textContaining('Blue pen'), findsWidgets);
      // The history is further down the list, which builds lazily.
      await t.scrollUntilVisible(
        find.textContaining('RS-000011'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('RS-000011'), findsWidgets);
    });

    testWidgets('deactivating asks first and only then changes it', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/coupons/c1');
      await t.tap(find.byTooltip('Actions'));
      await t.pumpAndSettle();
      await t.tap(find.text('Deactivate'));
      await t.pumpAndSettle();
      expect(find.text('Deactivate coupon'), findsOneWidget);

      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(repo.statuses, isEmpty);

      await t.tap(find.byTooltip('Actions'));
      await t.pumpAndSettle();
      await t.tap(find.text('Deactivate'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Deactivate'));
      await t.pumpAndSettle();
      expect(repo.statuses, [('c1', 'INACTIVE')]);
    });

    testWidgets('a draft is activated after confirming', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/coupons/c2');
      await t.tap(find.byTooltip('Actions'));
      await t.pumpAndSettle();
      await t.tap(find.text('Activate'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Activate'));
      await t.pumpAndSettle();
      expect(repo.statuses, [('c2', 'ACTIVE')]);
    });

    testWidgets('archiving asks first and cannot be skipped', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/coupons/c1');
      await t.tap(find.byTooltip('Actions'));
      await t.pumpAndSettle();
      await t.tap(find.text('Archive'));
      await t.pumpAndSettle();
      expect(find.text('Archive coupon'), findsOneWidget);
      expect(repo.archived, isEmpty);
      await t.tap(find.widgetWithText(FilledButton, 'Archive'));
      await t.pumpAndSettle();
      expect(repo.archived, ['c1']);
    });

    testWidgets('an archived coupon offers no actions', (t) async {
      final repo = _Repo()..coupons = [_coupon(status: 'ARCHIVED')];
      await _pump(t, repo, '/coupons/c1');
      expect(find.byTooltip('Actions'), findsNothing);
    });
  });

  group('statistics screen', () {
    testWidgets('shows every figure from the server', (t) async {
      await _pump(t, _Repo(), '/coupons/c1/statistics');
      expect(find.text('Total redemptions'), findsOneWidget);
      expect(find.text('Remaining capacity'), findsOneWidget);
      expect(find.text('93'), findsOneWidget);
      expect(find.text('Discount granted'), findsOneWidget);
      expect(find.text('Active reservations'), findsOneWidget);
      expect(find.text('Released reservations'), findsOneWidget);
      expect(find.text('Expired reservations'), findsOneWidget);
    });
  });

  group('form', () {
    testWidgets('an empty form shows what is missing and sends nothing', (
      t,
    ) async {
      final repo = _Repo();
      await _pump(t, repo, '/coupons/new');
      await t.tap(find.text('Create coupon'));
      await t.pumpAndSettle();
      expect(find.text('Required'), findsWidgets);
      expect(find.text('Check the highlighted fields'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('a valid form creates the coupon once', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/coupons/new');
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(0), 'SPRING10');
      await t.enterText(fields.at(1), 'Spring sale');
      await t.pumpAndSettle();
      // Percentage is the default; the next money field is its value.
      await t.enterText(fields.at(3), '10');
      await t.pumpAndSettle();
      await t.tap(find.text('Create coupon'));
      await t.pumpAndSettle();

      expect(repo.created, hasLength(1));
      final d = repo.created.single;
      expect(d.code, 'SPRING10');
      expect(d.discountValue, '10');
      expect(d.status, CouponStatus.draft);
    });

    testWidgets('a server refusal stays on the form with the message', (
      t,
    ) async {
      final repo = _Repo()
        ..createFailure = const ConflictFailure('Another coupon has this code');
      await _pump(t, repo, '/coupons/new');
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(0), 'SPRING10');
      await t.enterText(fields.at(1), 'Spring sale');
      await t.enterText(fields.at(3), '10');
      await t.pumpAndSettle();
      await t.tap(find.text('Create coupon'));
      await t.pumpAndSettle();
      expect(find.textContaining('Another coupon has this code'), findsWidgets);
      expect(find.text('Create coupon'), findsWidgets);
    });

    testWidgets('editing sends nothing when nothing changed', (t) async {
      final repo = _Repo();
      await _pump(t, repo, '/coupons/c1/edit');
      expect(find.text('Save changes'), findsOneWidget);
      await t.tap(find.text('Save changes'));
      await t.pumpAndSettle();
      expect(repo.updated, isEmpty);
    });

    testWidgets('an archived coupon cannot be edited', (t) async {
      final repo = _Repo()..coupons = [_coupon(status: 'ARCHIVED')];
      await _pump(t, repo, '/coupons/c1/edit');
      expect(find.text('An archived coupon cannot be edited.'), findsOneWidget);
    });
  });
}
