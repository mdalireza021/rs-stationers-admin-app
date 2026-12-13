import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/providers/auth_providers.dart';
import 'permissions.dart';
import '../features/catalog_attributes/presentation/screens/attribute_form_screen.dart';
import '../features/catalog_attributes/presentation/screens/category_attributes_screen.dart';
import '../features/catalog_groups/domain/entities/catalog_group.dart';
import '../features/catalog_groups/presentation/screens/catalog_group_form_screen.dart';
import '../features/catalog_inventory/presentation/screens/reservations_screen.dart';
import '../features/catalog_inventory/presentation/screens/stock_adjust_screen.dart';
import '../features/catalog_inventory/presentation/screens/stock_detail_screen.dart';
import '../features/catalog_products/presentation/screens/catalog_images_screen.dart';
import '../features/catalog_products/presentation/screens/catalog_product_form_screen.dart';
import '../features/catalog_products/presentation/screens/specifications_screen.dart';
import '../features/catalog_variants/presentation/screens/prices_screen.dart';
import '../features/catalog_variants/presentation/screens/variant_axes_screen.dart';
import '../features/catalog_variants/presentation/screens/variant_form_screen.dart';
import '../features/catalog_variants/presentation/screens/variant_generator_screen.dart';
import '../features/catalog_variants/presentation/screens/variants_screen.dart';
import '../features/coupons/presentation/screens/coupon_details_screen.dart';
import '../features/coupons/presentation/screens/coupon_form_screen.dart';
import '../features/coupons/presentation/screens/coupon_statistics_screen.dart';
import '../features/orders/presentation/screens/order_items_edit_screen.dart';
import '../features/system_management/presentation/providers/system_providers.dart'
    show JobSource;
import '../features/system_management/presentation/screens/system_job_screen.dart';
import '../features/system_management/presentation/screens/system_restore_screen.dart';
import '../features/languages/domain/entities/language.dart';
import '../features/languages/presentation/screens/entity_translation_screen.dart';
import '../features/languages/presentation/screens/language_form_screen.dart';
import '../features/languages/presentation/screens/language_translations_screen.dart';
import '../features/widget_zones/presentation/screens/widget_zone_details_screen.dart';
import '../features/widget_zones/presentation/screens/widget_zone_form_screen.dart';
import '../features/widget_zones/presentation/screens/zone_product_picker_screen.dart';
import 'ui/tokens.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/customers/presentation/screens/customer_address_form_screen.dart';
import '../features/customers/presentation/screens/customer_detail_screen.dart';
import '../features/mobile_devices/presentation/screens/mobile_device_detail_screen.dart';
import '../features/orders/presentation/screens/order_address_edit_screen.dart';
import '../features/orders/presentation/screens/order_detail_screen.dart';
import '../features/directory/presentation/screens/directory_import_screen.dart';
import '../features/directory/presentation/screens/district_form_screen.dart';
import '../features/home_sliders/presentation/screens/slider_form_screen.dart';
import '../features/activity_log/domain/entities/activity_log_entry.dart';
import '../features/activity_log/presentation/screens/activity_log_detail_screen.dart';
import '../features/push/domain/entities/push.dart';
import '../features/push/presentation/screens/push_detail_screen.dart';
import '../features/push/presentation/screens/push_event_form_screen.dart';
import '../features/push/presentation/screens/push_template_form_screen.dart';
import '../features/shipping/presentation/screens/shipping_districts_screen.dart';
import '../features/shipping/presentation/screens/shipping_method_screen.dart';
import '../shell/areas.dart';
import '../shell/home_shell.dart';

/// Where the router sends the user for a given auth state; null means stay.
///
/// [denied] are permissions the server refused; their areas are not reachable.
String? authRedirect(
  AuthStatus status,
  String location, {
  Set<String> denied = const {},
}) {
  final onAuthPage = location == '/login' || location == '/splash';
  switch (status) {
    case AuthStatus.checking:
      return location == '/splash' ? null : '/splash';
    case AuthStatus.unauthenticated:
      return location == '/login' ? null : '/login';
    case AuthStatus.authenticated:
      final open = allowedAreas(denied);
      final home = open.isEmpty ? '/dashboard' : open.first.path;
      if (onAuthPage || location == '/') return home;
      final area = areaForPath(location);
      if (area != null &&
          denied.contains(area.permission) &&
          home != location) {
        return home;
      }
      return null;
  }
}

/// The app's top navigator; its context reaches the root ScaffoldMessenger.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

String _text(GoRouterState state, String name) =>
    state.pathParameters[name] ?? '';

int _intParam(GoRouterState state, String name) =>
    int.tryParse(state.pathParameters[name] ?? '') ?? 0;

/// The screens of the new catalog, over the shell. A fixed segment is listed
/// before the parameter that would also match it.
final _catalogRoutes = <(String, Widget Function(GoRouterState))>[
  (
    '/system/restore',
    (s) => SystemRestoreScreen(
      type: s.uri.queryParameters['type'] ?? 'BACKUP',
      id: s.uri.queryParameters['id'],
    ),
  ),
  (
    '/system/jobs/:id',
    (s) => SystemJobScreen(
      id: _intParam(s, 'id'),
      source: JobSource.values.firstWhere(
        (e) => e.name == s.uri.queryParameters['source'],
        orElse: () => JobSource.job,
      ),
    ),
  ),
  ('/languages/new', (_) => const LanguageFormScreen()),
  ('/languages/:id/edit', (s) => LanguageFormScreen(id: _intParam(s, 'id'))),
  (
    '/languages/:id/translations',
    (s) => LanguageTranslationsScreen(languageId: _intParam(s, 'id')),
  ),
  (
    '/languages/:id/translate/:type/:entityId',
    (s) => EntityTranslationScreen(
      keyOf: TranslationKey(
        TranslatableEntity.fromWire(s.pathParameters['type']) ??
            TranslatableEntity.product,
        _intParam(s, 'entityId'),
        _intParam(s, 'id'),
      ),
    ),
  ),
  ('/widget-zones/new', (_) => const WidgetZoneFormScreen()),
  (
    '/widget-zones/:id/edit',
    (s) => WidgetZoneFormScreen(id: _intParam(s, 'id')),
  ),
  (
    '/widget-zones/:id/add-products',
    (s) => ZoneProductPickerScreen(zoneId: _intParam(s, 'id')),
  ),
  (
    '/widget-zones/:id',
    (s) => WidgetZoneDetailsScreen(zoneId: _intParam(s, 'id')),
  ),
  ('/coupons/new', (_) => const CouponFormScreen()),
  ('/coupons/:id/edit', (s) => CouponFormScreen(id: _text(s, 'id'))),
  ('/coupons/:id', (s) => CouponDetailsScreen(couponId: _text(s, 'id'))),
  (
    '/coupons/:id/statistics',
    (s) => CouponStatisticsScreen(couponId: _text(s, 'id')),
  ),
  for (final kind in GroupKind.values) ...[
    (
      '${kind.route}/new',
      (s) => CatalogGroupFormScreen(
        kind: kind,
        parentId: int.tryParse(s.uri.queryParameters['parent'] ?? ''),
      ),
    ),
    (
      '${kind.route}/:id',
      (s) => CatalogGroupFormScreen(kind: kind, id: _intParam(s, 'id')),
    ),
  ],
  (
    '/categories/:id/attributes',
    (s) => CategoryAttributesScreen(categoryId: _intParam(s, 'id')),
  ),
  ('/attributes/new', (_) => const AttributeFormScreen()),
  ('/attributes/:id', (s) => AttributeFormScreen(id: _intParam(s, 'id'))),
  ('/products/new', (_) => const CatalogProductFormScreen()),
  ('/products/:id', (s) => CatalogProductFormScreen(id: _intParam(s, 'id'))),
  (
    '/products/:id/specifications',
    (s) => SpecificationsScreen(productId: _intParam(s, 'id')),
  ),
  (
    '/products/:id/images',
    (s) => CatalogImagesScreen(
      owner: (productId: _intParam(s, 'id'), variantId: null),
    ),
  ),
  (
    '/products/:id/variants',
    (s) => VariantsScreen(productId: _intParam(s, 'id')),
  ),
  (
    '/products/:id/variants/new',
    (s) => VariantFormScreen(productId: _intParam(s, 'id')),
  ),
  (
    '/products/:id/variants/axes',
    (s) => VariantAxesScreen(productId: _intParam(s, 'id')),
  ),
  (
    '/products/:id/variants/generate',
    (s) => VariantGeneratorScreen(productId: _intParam(s, 'id')),
  ),
  (
    '/products/:id/variants/:variantId',
    (s) => VariantFormScreen(
      productId: _intParam(s, 'id'),
      variantId: _intParam(s, 'variantId'),
    ),
  ),
  (
    '/products/:id/variants/:variantId/images',
    (s) => CatalogImagesScreen(
      owner: (
        productId: _intParam(s, 'id'),
        variantId: _intParam(s, 'variantId'),
      ),
    ),
  ),
  ('/products/:id/prices', (s) => PricesScreen(productId: _intParam(s, 'id'))),
  (
    '/products/:id/prices/bulk',
    (s) => BulkPricesScreen(productId: _intParam(s, 'id')),
  ),
  (
    '/products/:id/prices/:variantId',
    (s) => PriceFormScreen(
      productId: _intParam(s, 'id'),
      variantId: _intParam(s, 'variantId'),
    ),
  ),
  (
    '/stock/adjust',
    (s) => StockAdjustScreen(
      variantId: int.tryParse(s.uri.queryParameters['variant'] ?? ''),
    ),
  ),
  (
    '/stock/:variantId',
    (s) => StockDetailScreen(variantId: _intParam(s, 'variantId')),
  ),
  ('/reservations', (_) => const ReservationsScreen()),
  ('/reservations/:id', (s) => ReservationScreen(id: _intParam(s, 'id'))),
  (
    '/orders/:id/items',
    (s) => OrderItemsEditScreen(orderId: _intParam(s, 'id')),
  ),
];

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.listen(deniedPermissionsProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) => authRedirect(
      ref.read(authControllerProvider).status,
      state.matchedLocation,
      denied: ref.read(deniedPermissionsProvider),
    ),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/orders/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: OrderDetailScreen(
            orderId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
          ),
        ),
      ),
      GoRoute(
        path: '/orders/:id/addresses',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: OrderAddressEditScreen(orderId: _intParam(state, 'id')),
        ),
      ),
      GoRoute(
        path: '/shipping/districts',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: ShippingDistrictsScreen(
            methodId: int.tryParse(state.uri.queryParameters['method'] ?? ''),
            unmappedOnly: state.uri.queryParameters['unmapped'] == 'true',
          ),
        ),
      ),
      GoRoute(
        path: '/shipping/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: ShippingMethodScreen(methodId: _intParam(state, 'id')),
        ),
      ),
      GoRoute(
        path: '/customers/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: CustomerDetailScreen(customerId: _intParam(state, 'id')),
        ),
      ),
      GoRoute(
        path: '/customers/:id/addresses/new',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: CustomerAddressFormScreen(customerId: _intParam(state, 'id')),
        ),
      ),
      GoRoute(
        path: '/customers/:id/addresses/:addressId',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: CustomerAddressFormScreen(
            customerId: _intParam(state, 'id'),
            addressId: _intParam(state, 'addressId'),
          ),
        ),
      ),
      GoRoute(
        path: '/activity/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return MaterialPage(
            key: state.pageKey,
            child: ActivityLogDetailScreen(
              activityLogId: _intParam(state, 'id'),
              entry: extra is ActivityLogEntry ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/mobile-devices/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: MobileDeviceDetailScreen(
            mobileDeviceId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
          ),
        ),
      ),
      GoRoute(
        path: '/directory/new',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) =>
            MaterialPage(key: state.pageKey, child: const DistrictFormScreen()),
      ),
      GoRoute(
        path: '/directory/import',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const DirectoryImportScreen(),
        ),
      ),
      GoRoute(
        path: '/directory/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: DistrictFormScreen(districtId: _intParam(state, 'id')),
        ),
      ),
      GoRoute(
        path: '/sliders/new',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) =>
            MaterialPage(key: state.pageKey, child: const SliderFormScreen()),
      ),
      GoRoute(
        path: '/sliders/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: SliderFormScreen(sliderId: _intParam(state, 'id')),
        ),
      ),
      GoRoute(
        path: '/push/templates/new',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const PushTemplateFormScreen(),
        ),
      ),
      GoRoute(
        path: '/push/templates/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: PushTemplateFormScreen(templateId: _intParam(state, 'id')),
        ),
      ),
      GoRoute(
        path: '/push/order-events/:event',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: PushEventFormScreen(
            event: state.pathParameters['event'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/push/history/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return MaterialPage(
            key: state.pageKey,
            child: PushDetailScreen(
              push: extra is PushNotification ? extra : null,
            ),
          );
        },
      ),
      for (final (path, build) in _catalogRoutes)
        GoRoute(
          path: path,
          parentNavigatorKey: rootNavigatorKey,
          pageBuilder: (context, state) =>
              MaterialPage(key: state.pageKey, child: build(state)),
        ),
      ShellRoute(
        builder: (context, state, child) =>
            HomeShell(location: state.matchedLocation, child: child),
        routes: [
          for (final a in adminAreas)
            GoRoute(
              path: a.path,
              // A quick fade between sections, not a slide: they are peers.
              pageBuilder: (context, state) => CustomTransitionPage(
                key: state.pageKey,
                transitionDuration: Motion.fast,
                reverseTransitionDuration: Motion.fast,
                transitionsBuilder: (_, animation, _, child) => FadeTransition(
                  opacity: CurveTween(curve: Motion.curve).animate(animation),
                  child: child,
                ),
                child: a.builder(context),
              ),
            ),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text('Page not found: ${state.uri}'))),
  );
});
