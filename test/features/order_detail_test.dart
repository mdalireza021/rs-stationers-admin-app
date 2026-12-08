import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_input.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_settings.dart';
import 'package:rs_sta_admin_app/features/orders/data/models/order_detail_model.dart';
import 'package:rs_sta_admin_app/features/orders/domain/entities/order_detail.dart';
import 'package:rs_sta_admin_app/features/orders/domain/entities/order_summary.dart';
import 'package:rs_sta_admin_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:rs_sta_admin_app/features/orders/presentation/providers/orders_providers.dart';
import 'package:rs_sta_admin_app/features/orders/presentation/screens/order_detail_screen.dart';

Map<String, dynamic> _json({
  String status = 'Pending',
  String payment = 'Pending',
  String shipping = 'NotYetShipped',
  bool editable = true,
}) => {
  'orderId': 1,
  'customOrderNumber': 'RS-000001',
  'customerId': null,
  'customerEmail': null,
  'orderStatus': status,
  'paymentStatus': payment,
  'shippingStatus': shipping,
  'paymentMethodName': 'Cash on delivery',
  'shippingMethodName': 'Standard delivery',
  'shippingAddress': {
    'addressType': 2,
    'fullName': 'Jane Doe',
    'email': null,
    'phone': '+8801700000000',
    'districtId': 14,
    'districtName': 'Dhaka',
    'cityId': 6,
    'cityName': 'Mirpur',
    'streetAddress': 'House 12, Road 5',
    'zipPostalCode': '1216',
  },
  'billingAddress': {
    'addressType': 1,
    'fullName': 'Jane',
    'phone': null,
    'districtId': 1,
    'districtName': 'Bandarban',
    'cityId': null,
    'cityName': null,
    'streetAddress': null,
  },
  'items': [
    {
      'productId': 1001,
      'productName': 'Classic Canvas Sneaker',
      'sku': null,
      'attributeInfo': 'Size: L',
      'quantity': 2,
      'unitPrice': 1450,
      'subTotal': 2900,
      'discount': 0,
    },
  ],
  'orderSubtotal': 2900,
  'orderSubTotalDiscount': 0,
  'orderShipping': 60,
  'paymentMethodAdditionalFee': 0,
  'orderDiscount': 100,
  'orderTotal': 2860,
  'discounts': [],
  'customerNote': null,
  'notes': [
    {
      'note': 'Packed',
      'displayToCustomer': false,
      'createdAt': '2026-01-01T00:00:00.000Z',
    },
  ],
  'createdAt': '2026-01-01T00:00:00.000Z',
  'updatedAt': '2026-01-02T00:00:00.000Z',
  'editable': editable,
};

class _Repo implements OrdersRepository {
  _Repo(this.next);
  Result<OrderDetail> next;
  var loads = 0;
  final ran = <OrderAction>[];

  @override
  Future<Result<OrderDetail>> getOrder(int id) async {
    loads++;
    return Ok(orderDetailFromJson(_json()));
  }

  @override
  Future<Result<OrderDetail>> runAction(int id, OrderAction action) async {
    ran.add(action);
    return next;
  }

  @override
  Future<Result<OrderDetail>> addNote(
    int id,
    String note, {
    required bool displayToCustomer,
  }) async => next;

  @override
  Future<Result<Paged<OrderSummary>>> getOrders(ListParams params) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateAddresses(
    int id, {
    required DateTime updatedAt,
    required AddressSettings settings,
    AddressInput? shipping,
    AddressInput? billing,
    bool recalculateShipping = false,
  }) => throw UnimplementedError();
}

Future<_Repo> _pump(WidgetTester t, Result<OrderDetail> next) async {
  final repo = _Repo(next);
  await t.pumpWidget(
    ProviderScope(
      overrides: [ordersRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: OrderDetailScreen(orderId: 1)),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

void main() {
  test('model parses nulls and builds a readable address', () {
    final o = orderDetailFromJson(_json());
    expect(o.customerId, isNull);
    expect(o.shippingAddress.fullName, 'Jane Doe');
    expect(o.shippingAddress.addressType, AddressType.office);
    expect(o.shippingAddress.cityId, 6);
    expect(o.shippingAddress.lines, [
      'House 12, Road 5',
      'Mirpur, Dhaka',
      '1216',
    ]);
    expect(o.billingAddress.fullName, 'Jane');
    expect(o.billingAddress.phone, isNull);
    expect(o.billingAddress.lines, ['Bandarban']);
    expect(o.updatedAt, DateTime.utc(2026, 1, 2));
  });

  test('actions offered follow the order state', () {
    List<OrderAction> a(Map<String, dynamic> j) =>
        orderDetailFromJson(j).availableActions;
    expect(a(_json()), [
      OrderAction.process,
      OrderAction.ship,
      OrderAction.markPaid,
      OrderAction.cancel,
    ]);
    expect(
      a(
        _json(
          status: 'Processing',
          payment: 'Paid',
          shipping: 'Shipped',
          editable: false,
        ),
      ),
      [OrderAction.deliver, OrderAction.returned],
    );
    expect(a(_json(status: 'Cancelled', editable: false)), isEmpty);
    expect(a(_json(status: 'Complete', shipping: 'Delivered')), isEmpty);
  });

  testWidgets('shows the order and runs an action', (t) async {
    final repo = await _pump(t, Ok(orderDetailFromJson(_json())));
    expect(find.text('RS-000001'), findsOneWidget);
    expect(find.text('Classic Canvas Sneaker'), findsOneWidget);
    expect(find.text('Jane Doe (Office)'), findsOneWidget);
    expect(find.byTooltip('Edit addresses'), findsOneWidget);
    await t.tap(find.text('Start processing'));
    await t.pumpAndSettle();
    expect(repo.ran, [OrderAction.process]);
    expect(repo.loads, 2); // reloaded after success
  });

  testWidgets('a 409 shows the reason and reloads the order', (t) async {
    final repo = await _pump(
      t,
      const Err(
        ConflictFailure('Conflict.', ['The order was already shipped.']),
      ),
    );
    await t.tap(find.text('Mark shipped'));
    await t.pumpAndSettle();
    expect(find.textContaining('already shipped'), findsOneWidget);
    expect(repo.loads, 2);
  });

  testWidgets('cancelling asks for confirmation first', (t) async {
    final repo = await _pump(t, Ok(orderDetailFromJson(_json())));
    await t.ensureVisible(find.text('Cancel order'));
    await t.tap(find.text('Cancel order'));
    await t.pumpAndSettle();
    expect(repo.ran, isEmpty);
    await t.tap(find.widgetWithText(TextButton, 'Cancel'));
    await t.pumpAndSettle();
    expect(repo.ran, isEmpty);
  });
}
