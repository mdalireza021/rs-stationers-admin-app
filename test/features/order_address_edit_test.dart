import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/files/domain/exported_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/picked_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/transfer_control.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/directory_import_result.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_input.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_settings.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/repositories/address_settings_repository.dart';
import 'package:rs_sta_admin_app/features/addresses/presentation/providers/address_settings_providers.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_detail.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/place_input.dart';
import 'package:rs_sta_admin_app/features/directory/data/models/city_model.dart';
import 'package:rs_sta_admin_app/features/directory/data/models/district_summary_model.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/city.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_summary.dart';
import 'package:rs_sta_admin_app/features/directory/domain/repositories/directory_repository.dart';
import 'package:rs_sta_admin_app/features/directory/presentation/providers/directory_providers.dart';
import 'package:rs_sta_admin_app/features/orders/data/models/order_detail_model.dart';
import 'package:rs_sta_admin_app/features/orders/domain/entities/order_detail.dart';
import 'package:rs_sta_admin_app/features/orders/domain/entities/order_summary.dart';
import 'package:rs_sta_admin_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:rs_sta_admin_app/features/orders/presentation/providers/orders_providers.dart';
import 'package:rs_sta_admin_app/features/orders/presentation/screens/order_address_edit_screen.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

const _address = <String, dynamic>{
  'addressType': 1,
  'fullName': 'Test Customer 1',
  'streetAddress': 'House 12, Road 5',
  'email': null,
  'phone': '+8801700000001',
  'districtId': 14,
  'districtName': 'Dhaka',
  'cityId': 6,
  'cityName': 'Mirpur',
  'zipPostalCode': '1216',
};

Map<String, dynamic> _order({required String updatedAt}) => {
  'orderId': 9,
  'customOrderNumber': 'RS-000009',
  'customerId': 1,
  'customerEmail': null,
  'orderStatus': 'Pending',
  'paymentStatus': 'Pending',
  'shippingStatus': 'NotYetShipped',
  'shippingAddress': _address,
  'billingAddress': _address,
  'items': [],
  'orderSubtotal': 0,
  'orderShipping': 60,
  'orderTotal': 60,
  'createdAt': '2026-12-08T07:00:00.000Z',
  'updatedAt': updatedAt,
  'editable': true,
};

class _Update {
  _Update(this.updatedAt, this.shipping, this.billing, this.recalculate);
  final DateTime updatedAt;
  final AddressInput? shipping, billing;
  final bool recalculate;
}

class _Orders implements OrdersRepository {
  var updatedAt = '2026-12-08T07:19:59.144Z';
  final updates = <_Update>[];
  Result<void> result = const Ok(null);
  var loads = 0;

  @override
  Future<Result<OrderDetail>> getOrder(int id) async {
    loads++;
    return Ok(orderDetailFromJson(_order(updatedAt: updatedAt)));
  }

  @override
  Future<Result<void>> updateItems(int id, OrderItemsEdit edit) async =>
      const Ok(null);

  @override
  Future<Result<void>> updateAddresses(
    int id, {
    required DateTime updatedAt,
    required AddressSettings settings,
    AddressInput? shipping,
    AddressInput? billing,
    bool recalculateShipping = false,
  }) async {
    updates.add(_Update(updatedAt, shipping, billing, recalculateShipping));
    return result;
  }

  @override
  Future<Result<Paged<OrderSummary>>> getOrders(ListParams params) =>
      throw UnimplementedError();
  @override
  Future<Result<OrderDetail>> runAction(int id, OrderAction action) =>
      throw UnimplementedError();
  @override
  Future<Result<OrderDetail>> addNote(
    int id,
    String note, {
    required bool displayToCustomer,
  }) => throw UnimplementedError();

  @override
  Future<Result<ExportedFile>> downloadInvoice(
    int id,
    String orderNumber, {
    ProgressListener? onProgress,
  }) => throw UnimplementedError();
}

class _Directory implements DirectoryRepository {
  @override
  Future<Result<DistrictDetail>> getDistrict(int districtId) =>
      throw UnimplementedError();

  @override
  Future<Result<DistrictDetail>> saveDistrict(int? id, PlaceInput input) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> deleteDistrict(int districtId) =>
      throw UnimplementedError();

  @override
  Future<Result<City>> getCity(int cityId) => throw UnimplementedError();

  @override
  Future<Result<City>> saveCity({
    required int districtId,
    int? cityId,
    required PlaceInput input,
  }) => throw UnimplementedError();

  @override
  Future<Result<void>> deleteCity(int cityId) => throw UnimplementedError();

  @override
  Future<Result<List<DistrictSummary>>> getPublishedDistricts() async => Ok([
    DistrictSummaryModel.fromJson({
      'districtId': 14,
      'name': 'Dhaka',
      'published': true,
      'displayOrder': 0,
      'cityCount': 1,
    }),
  ]);

  @override
  Future<Result<List<City>>> getPublishedCities(int districtId) async => Ok([
    CityModel.fromJson({
      'cityId': 6,
      'districtId': 14,
      'name': 'Mirpur',
      'published': true,
      'displayOrder': 0,
    }),
  ]);

  @override
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params) =>
      throw UnimplementedError();

  @override
  Future<Result<DirectoryImportResult>> importCsv(
    PickedFile file, {
    required bool dryRun,
    ProgressListener? onProgress,
  }) => throw UnimplementedError();

  @override
  Future<Result<ExportedFile>> exportCsv({ProgressListener? onProgress}) =>
      throw UnimplementedError();
}

class _Settings implements AddressSettingsRepository {
  @override
  Future<Result<AddressSettings>> load() async =>
      const Ok(AddressSettings.defaults);
  @override
  Future<Result<AddressSettings>> save(AddressSettings s) async => Ok(s);
}

Future<_Orders> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(900, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final orders = _Orders();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ordersRepositoryProvider.overrideWithValue(orders),
        directoryRepositoryProvider.overrideWithValue(_Directory()),
        addressSettingsRepositoryProvider.overrideWithValue(_Settings()),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/orders/9/addresses',
          routes: [
            GoRoute(
              path: '/orders/:id/addresses',
              builder: (_, _) => const OrderAddressEditScreen(orderId: 9),
            ),
            GoRoute(
              path: '/orders/:id',
              builder: (_, _) => const Scaffold(body: Text('Order page')),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return orders;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('sends updatedAt and only the address that changed', (t) async {
    final orders = await _pump(t);
    // Same addresses: one form, billing follows.
    expect(find.text('Billing address'), findsNothing);
    await _tap(t, find.text('Billing address is the same'));
    await t.enterText(
      find.widgetWithText(AppTextField, 'Full name *').last,
      'Jane Doe',
    );
    await _tap(t, find.text('Recalculate shipping'));
    await _tap(t, find.text('Save'));

    final u = orders.updates.single;
    expect(u.updatedAt, DateTime.utc(2026, 12, 8, 7, 19, 59, 144));
    expect(u.shipping, isNull);
    expect(u.billing?.fullName, 'Jane Doe');
    expect(u.billing?.cityId, 6);
    expect(u.recalculate, isTrue);
    expect(find.text('Order page'), findsOneWidget);
  });

  testWidgets('nothing changed sends nothing', (t) async {
    final orders = await _pump(t);
    await _tap(t, find.text('Save'));
    expect(orders.updates, isEmpty);
    expect(find.text('Nothing changed'), findsOneWidget);
  });

  testWidgets('a 409 reloads the order and the next save uses it', (t) async {
    final orders = await _pump(t)
      ..result = const Err(ConflictFailure('The order changed.'));
    await t.enterText(
      find.widgetWithText(AppTextField, 'Full name *'),
      'Jane Doe',
    );
    orders.updatedAt = '2026-12-08T08:00:00.000Z';
    await _tap(t, find.text('Save'));
    expect(find.textContaining('The order was reloaded'), findsOneWidget);
    expect(find.widgetWithText(AppTextField, 'Jane Doe'), findsOneWidget);

    orders.result = const Ok(null);
    await _tap(t, find.text('Save'));
    expect(orders.updates.last.updatedAt, DateTime.utc(2026, 12, 8, 8));
  });
}
