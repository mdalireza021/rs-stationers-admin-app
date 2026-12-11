// A failed request must show on screen, never throw while building.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rs_sta_admin_app/core/providers.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_settings.dart';
import 'package:rs_sta_admin_app/features/addresses/presentation/widgets/address_form_fields.dart';
import 'package:rs_sta_admin_app/features/catalog_groups/domain/entities/catalog_group.dart';
import 'package:rs_sta_admin_app/features/catalog_groups/presentation/screens/catalog_group_form_screen.dart';
import 'package:rs_sta_admin_app/features/catalog_products/presentation/screens/catalog_product_form_screen.dart';
import 'package:rs_sta_admin_app/features/catalog_products/presentation/screens/catalog_products_screen.dart';
import 'package:rs_sta_admin_app/features/customers/presentation/screens/customer_detail_screen.dart';
import 'package:rs_sta_admin_app/features/customers/presentation/widgets/address_place_text.dart';
import 'package:rs_sta_admin_app/features/home_sliders/presentation/screens/home_sliders_screen.dart';
import 'package:rs_sta_admin_app/features/orders/presentation/screens/order_detail_screen.dart';

/// Answers the paths in [ok]; every other request fails with a 500.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.ok);
  final Map<String, Object> ok;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final data = ok[options.path];
    return ResponseBody.fromString(
      jsonEncode({'success': data != null, 'message': 'Broken', 'data': data}),
      data == null ? 500 : 200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _pump(
  WidgetTester t,
  Widget child, {
  Map<String, Object> ok = const {},
}) async {
  t.view.physicalSize = const Size(1400, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(
          Dio(BaseOptions(baseUrl: 'https://api.test'))
            ..httpClientAdapter = _Adapter(ok),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(body: child),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  final screens = <String, Widget>{
    'customer detail': const CustomerDetailScreen(customerId: 1),
    'order detail': const OrderDetailScreen(orderId: 1),
    'products list': const CatalogProductsScreen(),
    'new product': const CatalogProductFormScreen(),
    'new category': const CatalogGroupFormScreen(kind: GroupKind.category),
    'address place': const AddressPlaceText(districtId: 14, cityId: 6),
  };
  for (final MapEntry(:key, :value) in screens.entries) {
    testWidgets('$key survives failed requests', (t) async {
      await _pump(t, value);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('address fields survive failed district and area lists', (
    t,
  ) async {
    final controller = AddressFormController()..districtId = 14;
    addTearDown(controller.dispose);
    await _pump(
      t,
      SingleChildScrollView(
        child: Form(
          child: AddressFormFields(
            controller: controller,
            settings: AddressSettings.defaults,
            fieldError: (_) => null,
            onFieldChanged: (_) {},
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('address fields survive a failed area list', (t) async {
    final controller = AddressFormController()..districtId = 14;
    addTearDown(controller.dispose);
    await _pump(
      t,
      SingleChildScrollView(
        child: Form(
          child: AddressFormFields(
            controller: controller,
            settings: AddressSettings.defaults,
            fieldError: (_) => null,
            onFieldChanged: (_) {},
          ),
        ),
      ),
      ok: {
        '/admin/directory/districts': {
          'items': [
            {
              'districtId': 14,
              'name': 'Dhaka',
              'published': true,
              'displayOrder': 0,
              'cityCount': 1,
            },
          ],
          'pageNumber': 1,
          'pageSize': 100,
          'totalCount': 1,
          'totalPages': 1,
        },
      },
    );
    // The area list is asked for only once the districts are in.
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Dhaka'), findsOneWidget);
    expect(find.text('Cities could not be loaded.'), findsOneWidget);
  });

  testWidgets('a customer shows without the address settings', (t) async {
    await _pump(
      t,
      const CustomerDetailScreen(customerId: 1),
      ok: {
        '/admin/customers/1': {'customerId': 1, 'email': 'jane@example.com'},
      },
    );
    expect(t.takeException(), isNull);
    expect(find.textContaining('jane@example.com'), findsWidgets);
  });

  testWidgets('slides show without category and brand names', (t) async {
    await _pump(
      t,
      const HomeSlidersScreen(),
      ok: {
        '/admin/home-sliders': [
          for (final (i, type) in ['Category', 'Manufacturer'].indexed)
            {
              'sliderId': i + 1,
              'pictureUrl': 'https://img.test/a.png',
              'linkType': type,
              'entityId': 7,
              'published': true,
            },
        ],
      },
    );
    t.takeException(); // the pictures cannot load in a test
    expect(find.textContaining('Category #7'), findsOneWidget);
    expect(find.textContaining('Brand #7'), findsOneWidget);
  });
}
