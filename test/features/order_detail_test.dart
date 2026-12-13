import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/files/domain/exported_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/file_services.dart';
import 'package:rs_sta_admin_app/core/files/domain/transfer_control.dart';
import 'package:rs_sta_admin_app/core/files/files_providers.dart';
import 'package:rs_sta_admin_app/core/notifications/domain/local_notifier.dart';
import 'package:rs_sta_admin_app/core/notifications/notifications_providers.dart';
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
  String? confirmedAt,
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
      'variantId': 501,
      'catalogProductId': 1001,
      'variantTitle': 'Classic Canvas Sneaker',
      'sku': null,
      'selectedAttributes': [
        {'name': 'Size', 'value': 'L'},
      ],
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
  'confirmedAt': ?confirmedAt,
  'editable': editable,
};

class _Repo implements OrdersRepository {
  _Repo(this.next, this.order);
  Result<OrderDetail> next;
  final Map<String, dynamic> order;
  var loads = 0;
  final ran = <OrderAction>[];
  Result<ExportedFile> invoice = Ok(
    ExportedFile(
      bytes: Uint8List.fromList([37, 80, 68, 70]),
      name: 'invoice-RS-000001.pdf',
      mimeType: 'application/pdf',
    ),
  );
  final invoiceCalls = <(int, String)>[];

  @override
  Future<Result<OrderDetail>> getOrder(int id) async {
    loads++;
    return Ok(orderDetailFromJson(order));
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
  }) => throw UnimplementedError();

  @override
  Future<Result<ExportedFile>> downloadInvoice(
    int id,
    String orderNumber, {
    ProgressListener? onProgress,
  }) async {
    invoiceCalls.add((id, orderNumber));
    onProgress?.call(1);
    return invoice;
  }
}

class _Notifier implements LocalNotifier {
  _Notifier({this.allowed = true});
  final bool allowed;
  final shown = <({int id, String title, String body, String payload})>[];

  @override
  Future<void> init(void Function(String payload) onTap) async {}

  @override
  Future<bool> ensurePermission() async => allowed;

  @override
  Future<void> showFileReady({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async => shown.add((id: id, title: title, body: body, payload: payload));

  @override
  Future<String?> launchPayload() async => null;

  @override
  Future<void> cancelAll() async {}
}

class _Store implements DownloadStore {
  final saved = <String, Uint8List>{};

  @override
  Future<String> save(Uint8List bytes, String name) async {
    saved[name] = bytes;
    return '/app/downloads/$name';
  }

  @override
  Future<void> prune({Duration maxAge = const Duration(days: 1)}) async {}

  @override
  Future<void> clear() async => saved.clear();
}

class _Opener implements FileOpener {
  _Opener([this.outcome = OpenOutcome.opened]);
  final OpenOutcome outcome;
  final opened = <String>[];

  @override
  Future<OpenOutcome> open(String path) async {
    opened.add(path);
    return outcome;
  }
}

Future<void> _pumpInvoice(
  WidgetTester t,
  _Repo repo, {
  required _Notifier notifier,
  required _Store store,
  required _Opener opener,
}) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ordersRepositoryProvider.overrideWithValue(repo),
        localNotifierProvider.overrideWithValue(notifier),
        downloadStoreProvider.overrideWithValue(store),
        fileOpenerProvider.overrideWithValue(opener),
      ],
      child: const MaterialApp(home: OrderDetailScreen(orderId: 1)),
    ),
  );
  await t.pumpAndSettle();
}

Future<_Repo> _pump(
  WidgetTester t,
  Result<OrderDetail> next, {
  Map<String, dynamic>? order,
}) async {
  final repo = _Repo(next, order ?? _json());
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

  test('new step dates parse, null when absent', () {
    expect(orderDetailFromJson(_json()).confirmedAt, isNull);
    expect(orderDetailFromJson(_json()).processingAt, isNull);
    expect(
      orderDetailFromJson(_json(confirmedAt: '2026-01-03T00:00:00.000Z'))
          .confirmedAt,
      DateTime.utc(2026, 1, 3),
    );
  });

  test('step follows order and shipping status', () {
    expect(orderStepOf('Pending', 'NotYetShipped'), OrderStep.placed);
    expect(orderStepOf('Confirmed', 'NotYetShipped'), OrderStep.confirmed);
    expect(orderStepOf('Processing', 'NotYetShipped'), OrderStep.processing);
    expect(orderStepOf('Processing', 'Shipped'), OrderStep.delivering);
    expect(orderStepOf('Processing', 'Delivered'), OrderStep.delivered);
    expect(orderStepOf('Complete', 'Delivered'), OrderStep.delivered);
    expect(orderStepOf('Cancelled', 'Shipped'), OrderStep.cancelled);
  });

  test('actions offered follow the doc table; steps cannot be skipped', () {
    List<OrderAction> a({
      String status = 'Pending',
      String payment = 'Pending',
      String shipping = 'NotYetShipped',
    }) => orderDetailFromJson(
      _json(status: status, payment: payment, shipping: shipping),
    ).availableActions;
    const c = OrderAction.cancel, m = OrderAction.markPaid;
    expect(a(), [OrderAction.confirm, c, m]);
    expect(a(status: 'Confirmed'), [OrderAction.process, c, m]);
    expect(a(status: 'Processing'), [OrderAction.ship, c, m]);
    expect(a(status: 'Processing', shipping: 'Shipped'), [
      OrderAction.deliver,
      OrderAction.returned,
      m,
    ]);
    expect(a(status: 'Processing', shipping: 'Delivered'), [m]);
    expect(a(status: 'Complete', payment: 'Paid', shipping: 'Delivered'), []);
    expect(a(status: 'Cancelled'), isEmpty);
    // A paid order cannot be cancelled or returned, and is not marked paid again.
    expect(a(status: 'Processing', payment: 'Paid'), [OrderAction.ship]);
    expect(a(status: 'Processing', payment: 'Paid', shipping: 'Shipped'), [
      OrderAction.deliver,
    ]);
  });

  testWidgets('shows the order and runs an action', (t) async {
    final repo = await _pump(t, Ok(orderDetailFromJson(_json())));
    expect(find.text('RS-000001'), findsOneWidget);
    expect(find.text('Classic Canvas Sneaker'), findsOneWidget);
    expect(find.byTooltip('Edit addresses'), findsOneWidget);
    expect(find.text('Start processing'), findsNothing);
    expect(find.text('Mark shipped'), findsNothing);
    await t.tap(find.text('Confirm order'));
    await t.pumpAndSettle();
    expect(repo.ran, [OrderAction.confirm]);
    expect(find.text('Progress'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Jane Doe (Office)'), 200);
    expect(find.text('Jane Doe (Office)'), findsOneWidget);
    expect(repo.loads, 2); // reloaded after success
  });

  testWidgets('a 409 shows the reason and reloads the order', (t) async {
    final repo = await _pump(
      t,
      const Err(
        ConflictFailure('Conflict.', ['The order was already shipped.']),
      ),
      order: _json(status: 'Processing'),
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

  group('invoice', () {
    _Repo repo() => _Repo(Ok(orderDetailFromJson(_json())), _json());

    testWidgets('saves the PDF and posts a notification that opens it', (
      t,
    ) async {
      final r = repo(), n = _Notifier(), s = _Store(), o = _Opener();
      await _pumpInvoice(t, r, notifier: n, store: s, opener: o);
      await t.tap(find.byTooltip('Download invoice'));
      await t.pumpAndSettle();
      expect(r.invoiceCalls, [(1, 'RS-000001')]);
      expect(s.saved.keys, ['invoice-RS-000001.pdf']);
      expect(n.shown, hasLength(1));
      expect(n.shown.single.id, 1);
      expect(n.shown.single.title, 'Invoice ready');
      expect(n.shown.single.payload, '/app/downloads/invoice-RS-000001.pdf');
      // Notification only: no toast, and nothing opened yet.
      expect(find.byType(SnackBar), findsNothing);
      expect(o.opened, isEmpty);
    });

    testWidgets('a server error shows the message and posts nothing', (
      t,
    ) async {
      final r = repo()..invoice = const Err(NotFoundFailure('Order not found'));
      final n = _Notifier(), s = _Store();
      await _pumpInvoice(t, r, notifier: n, store: s, opener: _Opener());
      await t.tap(find.byTooltip('Download invoice'));
      await t.pumpAndSettle();
      expect(find.text('Order not found'), findsOneWidget);
      expect(n.shown, isEmpty);
      expect(s.saved, isEmpty);
    });

    testWidgets('without notification permission a toast offers Open', (
      t,
    ) async {
      final n = _Notifier(allowed: false), o = _Opener();
      await _pumpInvoice(t, repo(), notifier: n, store: _Store(), opener: o);
      await t.tap(find.byTooltip('Download invoice'));
      await t.pumpAndSettle();
      expect(n.shown, isEmpty);
      expect(find.text('Invoice downloaded.'), findsOneWidget);
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      expect(o.opened, ['/app/downloads/invoice-RS-000001.pdf']);
    });

    testWidgets('opening a file that is gone says to download again', (
      t,
    ) async {
      final n = _Notifier(allowed: false);
      final o = _Opener(OpenOutcome.missing);
      await _pumpInvoice(t, repo(), notifier: n, store: _Store(), opener: o);
      await t.tap(find.byTooltip('Download invoice'));
      await t.pumpAndSettle();
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      expect(find.textContaining('Download it again'), findsOneWidget);
    });
  });
}
