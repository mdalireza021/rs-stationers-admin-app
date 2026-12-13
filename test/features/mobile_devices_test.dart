import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/mobile_devices/data/models/mobile_device_model.dart';
import 'package:rs_sta_admin_app/features/mobile_devices/domain/entities/mobile_device.dart';
import 'package:rs_sta_admin_app/features/mobile_devices/domain/repositories/mobile_devices_repository.dart';
import 'package:rs_sta_admin_app/features/mobile_devices/presentation/providers/mobile_devices_providers.dart';
import 'package:rs_sta_admin_app/features/mobile_devices/presentation/screens/mobile_device_detail_screen.dart';
import 'package:rs_sta_admin_app/features/mobile_devices/presentation/screens/mobile_devices_screen.dart';

Map<String, dynamic> _json({bool guest = true}) => {
  'mobileDeviceId': 1,
  'customerType': guest ? 'Guest' : 'Registered',
  'customerId': guest ? null : 7,
  'customerEmail': guest ? 'Guest' : 'jane@example.com',
  'deviceType': 10,
  'deviceTypeName': 'iOS',
  'deviceId': 'device-1',
  'subscriptionId': 'token-1',
  'createdOn': '2026-12-07T13:25:26.766Z',
  'updatedOn': '2026-12-07T13:25:26.766Z',
};

class _FakeRepo implements MobileDevicesRepository {
  _FakeRepo(this.detail);
  final Result<MobileDevice> detail;
  int listCalls = 0;

  @override
  Future<Result<Paged<MobileDevice>>> getMobileDevices(ListParams p) async {
    listCalls++;
    return Ok(
      Paged(
        items: [MobileDeviceModel.fromJson(_json(guest: false))],
        pageNumber: 1,
        pageSize: 20,
        totalCount: 1,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Result<MobileDevice>> getMobileDevice(int id) async => detail;
}

Future<void> _open(WidgetTester t, _FakeRepo repo) async {
  final router = GoRouter(
    initialLocation: '/mobile-devices',
    routes: [
      GoRoute(
        path: '/mobile-devices',
        builder: (_, _) => const Scaffold(body: MobileDevicesScreen()),
      ),
      GoRoute(
        path: '/mobile-devices/:id',
        builder: (_, _) => const MobileDeviceDetailScreen(mobileDeviceId: 1),
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [mobileDevicesRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('jane@example.com'));
  await t.pumpAndSettle();
}

void main() {
  test('the search text goes in the chosen parameter, never in q', () {
    Map<String, dynamic> query(String? text, Map<String, dynamic> extra) =>
        mobileDeviceParams(ListParams(query: text, extra: extra)).toQuery();

    expect(query(' jane ', {'searchBy': 'email', 'deviceType': '5'}), {
      'pageNumber': 1,
      'pageSize': 20,
      'deviceType': '5',
      'email': 'jane',
    });
    expect(query('AbC', {'searchBy': 'subscriptionId'}), {
      'pageNumber': 1,
      'pageSize': 20,
      'subscriptionId': 'AbC',
    });
    expect(query('  ', {'searchBy': 'email'}), {
      'pageNumber': 1,
      'pageSize': 20,
    });
  });

  test('parses guest and registered devices', () {
    final guest = MobileDeviceModel.fromJson(_json());
    expect(guest.isGuest, isTrue);
    expect(guest.customerId, isNull);

    final registered = MobileDeviceModel.fromJson(_json(guest: false));
    expect(registered.isGuest, isFalse);
    expect(registered.customerEmail, 'jane@example.com');
  });

  testWidgets('details of a guest hide the customer ID and email', (t) async {
    await _open(t, _FakeRepo(Ok(MobileDeviceModel.fromJson(_json()))));
    expect(find.text('Subscription ID'), findsOneWidget);
    expect(find.text('Customer ID'), findsNothing);
    expect(find.text('Customer email'), findsNothing);
  });

  testWidgets('a missing device goes back and reloads the list', (t) async {
    final repo = _FakeRepo(const Err(NotFoundFailure()));
    await _open(t, repo);
    expect(find.byType(MobileDevicesScreen), findsOneWidget);
    expect(find.byType(MobileDeviceDetailScreen), findsNothing);
    expect(find.text('This device record no longer exists.'), findsOneWidget);
    expect(repo.listCalls, 2);
  });

  testWidgets('a bare 403 is explained', (t) async {
    await _open(t, _FakeRepo(const Err(ForbiddenFailure('Forbidden'))));
    expect(find.text('Your account has no access to this.'), findsOneWidget);
  });
}
