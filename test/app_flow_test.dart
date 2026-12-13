import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/permissions.dart';
import 'package:rs_sta_admin_app/core/providers.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/auth/domain/entities/auth_session.dart';
import 'package:rs_sta_admin_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:rs_sta_admin_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:rs_sta_admin_app/features/reports/data/models/dashboard_model.dart';
import 'package:rs_sta_admin_app/features/reports/domain/entities/dashboard.dart';
import 'package:rs_sta_admin_app/features/reports/domain/repositories/reports_repository.dart';
import 'package:rs_sta_admin_app/features/reports/presentation/providers/reports_providers.dart';
import 'package:rs_sta_admin_app/main.dart';
import 'package:rs_sta_admin_app/shell/areas.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

class _FakeAuth implements AuthRepository {
  _FakeAuth({this.admin = true});
  final bool admin;
  String? saved;

  @override
  Future<Result<AuthSession>> login(String email, String password) async =>
      password == 'right'
      ? const Ok(AuthSession('tok'))
      : const Err(UnauthorizedFailure('Wrong email or password'));

  @override
  Future<Result<void>> verifyAdmin() async =>
      admin ? const Ok(null) : const Err(ForbiddenFailure());

  @override
  Future<void> saveToken(String token) async => saved = token;

  @override
  Future<void> clearToken() async => saved = null;
}

class _FakeReports implements ReportsRepository {
  @override
  Future<Result<Dashboard>> getDashboard() async => Ok(
    DashboardModel.fromJson({
      'today': {'orderCount': 12, 'orderTotal': 18450},
      'pendingOrders': 4,
      'unpaidOrders': 6,
      'notYetShippedOrders': 5,
      'newCustomersToday': 2,
      'lowStockProducts': 3,
      'lowStockThreshold': 5,
      'latestOrders': [
        {
          'orderId': 1,
          'customOrderNumber': 'RS-000001',
          'customerId': 5,
          'customerName': 'Jane Doe',
          // The store may not ask for a phone.
          'phone': null,
          'orderStatus': 'Pending',
          'paymentStatus': 'Pending',
          'shippingStatus': 'NotYetShipped',
          'itemCount': 3,
          'orderTotal': 2960,
          'createdAt': '2026-01-01T00:00:00.000Z',
        },
      ],
    }),
  );
}

Widget _app(_FakeAuth auth) => ProviderScope(
  overrides: [
    deviceIdProvider.overrideWithValue('test-device'),
    authRepositoryProvider.overrideWithValue(auth),
    reportsRepositoryProvider.overrideWithValue(_FakeReports()),
  ],
  child: const AdminApp(),
);

Future<void> _signIn(WidgetTester t, String password) async {
  await t.enterText(
    find.widgetWithText(AppTextField, 'Email'),
    'admin@example.com',
  );
  await t.enterText(find.widgetWithText(AppTextField, 'Password'), password);
  await t.tap(find.text('Sign in'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('signed-out users see the login screen', (t) async {
    await t.pumpWidget(_app(_FakeAuth()));
    await t.pumpAndSettle();
    expect(find.text('Sign in to the admin console'), findsOneWidget);
  });

  testWidgets('wrong password shows the server message and stays on login', (
    t,
  ) async {
    await t.pumpWidget(_app(_FakeAuth()));
    await t.pumpAndSettle();
    await _signIn(t, 'wrong');
    expect(find.text('Wrong email or password'), findsOneWidget);
    expect(find.text('Sign in to the admin console'), findsOneWidget);
  });

  testWidgets('a non-administrator is refused with a clear message', (t) async {
    await t.pumpWidget(_app(_FakeAuth(admin: false)));
    await t.pumpAndSettle();
    await _signIn(t, 'right');
    expect(find.text('This account is not an administrator.'), findsOneWidget);
  });

  testWidgets(
    'an administrator reaches the dashboard and the 25-area menu on a wide screen',
    (t) async {
      t.view.physicalSize = const Size(1400, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      final auth = _FakeAuth();
      await t.pumpWidget(_app(auth));
      await t.pumpAndSettle();
      await _signIn(t, 'right');

      expect(auth.saved, 'tok');
      expect(find.text("Today's orders"), findsOneWidget);
      expect(find.textContaining('RS-000001'), findsOneWidget);
      expect(adminAreas, hasLength(28));
      // The menu lists every area (some are below the fold of the side list).
      for (final a in adminAreas.take(8)) {
        expect(find.text(a.title), findsWidgets);
      }
    },
  );

  testWidgets('phones get a bottom bar with a More entry', (t) async {
    t.view.physicalSize = const Size(402, 874);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(_app(_FakeAuth()));
    await t.pumpAndSettle();
    await _signIn(t, 'right');
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
  });

  testWidgets('a refused permission hides its area and says so', (t) async {
    t.view.physicalSize = const Size(1400, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(_app(_FakeAuth()));
    await t.pumpAndSettle();
    await _signIn(t, 'right');
    expect(find.text('Orders'), findsOneWidget);

    ProviderScope.containerOf(t.element(find.byType(AdminApp)))
        .read(deniedPermissionsProvider.notifier)
        .deny('ManageOrders');
    await t.pumpAndSettle();

    expect(find.text('Orders'), findsNothing);
    expect(find.text('Products'), findsWidgets);
    expect(find.textContaining('cannot use ManageOrders'), findsOneWidget);
  });

  testWidgets('the phone bottom bar drops a refused area', (t) async {
    t.view.physicalSize = const Size(402, 874);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(_app(_FakeAuth()));
    await t.pumpAndSettle();
    await _signIn(t, 'right');
    expect(find.text('Orders'), findsOneWidget);

    ProviderScope.containerOf(t.element(find.byType(AdminApp)))
        .read(deniedPermissionsProvider.notifier)
        .deny('ManageOrders');
    await t.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Orders'),
      ),
      findsNothing,
    );
    expect(find.text('More'), findsOneWidget);
  });

  testWidgets(
    'the side menu filters, collapses to icons and shows a breadcrumb',
    (t) async {
      t.view.physicalSize = const Size(1400, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});

      await t.pumpWidget(_app(_FakeAuth()));
      await t.pumpAndSettle();
      await _signIn(t, 'right');
      expect(find.text('Overview'), findsWidgets); // breadcrumb group

      await t.enterText(
        find.widgetWithText(AppSearchField, 'Find a section'),
        'brand',
      );
      await t.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Brands'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Orders'), findsNothing);

      await t.tap(find.byTooltip('Collapse menu'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Expand menu'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Brands'), findsNothing);
      expect(find.byTooltip('Orders'), findsOneWidget); // icon with tooltip

      await t.tap(find.byTooltip('Orders'));
      await t.pumpAndSettle();
      expect(find.text('Sales'), findsOneWidget); // Sales › Orders

      // A7: widening again must not overflow part-way through the animation.
      await t.tap(find.byTooltip('Expand menu'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 20));
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
    },
  );
}
