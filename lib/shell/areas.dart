import 'package:material_ui/material_ui.dart';

import '../features/activity_log/presentation/screens/activity_log_screen.dart';
import '../features/addresses/presentation/screens/address_settings_screen.dart';
import '../features/catalog_attributes/presentation/screens/attributes_screen.dart';
import '../features/catalog_groups/domain/entities/catalog_group.dart';
import '../features/catalog_groups/presentation/screens/catalog_groups_screen.dart';
import '../features/catalog_inventory/presentation/screens/stock_screen.dart';
import '../features/catalog_products/presentation/screens/catalog_products_screen.dart';
import '../features/coupons/presentation/screens/coupons_screen.dart';
import '../features/current_carts/presentation/screens/current_carts_screen.dart';
import '../features/customers/presentation/screens/customers_screen.dart';
import '../features/directory/presentation/screens/directory_screen.dart';
import '../features/home_sliders/presentation/screens/home_sliders_screen.dart';
import '../features/maintenance/presentation/screens/maintenance_screen.dart';
import '../features/message_queue/presentation/screens/message_queue_screen.dart';
import '../features/message_templates/presentation/screens/message_templates_screen.dart';
import '../features/languages/presentation/screens/languages_screen.dart';
import '../features/mobile_config/presentation/screens/mobile_config_screen.dart';
import '../features/mobile_devices/presentation/screens/mobile_devices_screen.dart';
import '../features/orders/presentation/screens/orders_screen.dart';
import '../features/pictures/presentation/screens/pictures_screen.dart';
import '../features/push/presentation/screens/push_screen.dart';
import '../features/push/presentation/screens/push_settings_screen.dart';
import '../features/reports/presentation/screens/dashboard_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/shipping/presentation/screens/shipping_screen.dart';
import '../features/system_management/presentation/screens/system_screen.dart';
import '../features/topics/presentation/screens/topics_screen.dart';
import '../features/widget_zones/presentation/screens/widget_zones_screen.dart';

enum NavGroup {
  overview('Overview'),
  sales('Sales'),
  catalog('Catalog'),
  customers('Customers'),
  content('Content'),
  mobileApi('Mobile API'),
  store('Store setup'),
  settings('Settings'),
  system('System');

  const NavGroup(this.label);
  final String label;
}

/// One section of the admin app: its route, menu entry and the API permission it needs.
class AdminArea {
  const AdminArea(
    this.path,
    this.title,
    this.icon,
    this.group,
    this.permission,
    this.builder,
  );
  final String path;
  final String title;
  final IconData icon;
  final NavGroup group;
  final String permission;
  final WidgetBuilder builder;
}

/// All 27 areas of the admin API. Administrators hold every permission today;
/// areas whose [AdminArea.permission] the server refuses are hidden (see
/// `core/permissions.dart`).
final adminAreas = <AdminArea>[
  AdminArea(
    '/dashboard',
    'Dashboard',
    Icons.space_dashboard_outlined,
    NavGroup.overview,
    'ViewReports',
    (_) => const DashboardScreen(),
  ),
  AdminArea(
    '/orders',
    'Orders',
    Icons.receipt_long_outlined,
    NavGroup.sales,
    'ManageOrders',
    (_) => const OrdersScreen(),
  ),
  AdminArea(
    '/coupons',
    'Coupons',
    Icons.local_offer_outlined,
    NavGroup.sales,
    'ManageCoupons',
    (_) => const CouponsScreen(),
  ),
  AdminArea(
    '/carts',
    'Current carts',
    Icons.shopping_cart_outlined,
    NavGroup.sales,
    'ManageCurrentCarts',
    (_) => const CurrentCartsScreen(),
  ),
  AdminArea(
    '/products',
    'Products',
    Icons.inventory_2_outlined,
    NavGroup.catalog,
    'ManageCatalog',
    (_) => const CatalogProductsScreen(),
  ),
  AdminArea(
    '/categories',
    'Categories',
    Icons.category_outlined,
    NavGroup.catalog,
    'ManageCatalog',
    (_) => const CatalogGroupsScreen(kind: GroupKind.category),
  ),
  AdminArea(
    '/manufacturers',
    'Brands',
    Icons.workspace_premium_outlined,
    NavGroup.catalog,
    'ManageCatalog',
    (_) => const CatalogGroupsScreen(kind: GroupKind.brand),
  ),
  AdminArea(
    '/attributes',
    'Attributes',
    Icons.tune_rounded,
    NavGroup.catalog,
    'ManageCatalog',
    (_) => const AttributesScreen(),
  ),
  AdminArea(
    '/stock',
    'Stock',
    Icons.warehouse_outlined,
    NavGroup.catalog,
    'ManageCatalog',
    (_) => const StockScreen(),
  ),
  AdminArea(
    '/pictures',
    'Pictures',
    Icons.photo_library_outlined,
    NavGroup.catalog,
    'ManageCatalog',
    (_) => const PicturesScreen(),
  ),
  AdminArea(
    '/customers',
    'Customers',
    Icons.people_outline,
    NavGroup.customers,
    'ManageCustomers',
    (_) => const CustomersScreen(),
  ),
  AdminArea(
    '/sliders',
    'Home sliders',
    Icons.view_carousel_outlined,
    NavGroup.content,
    'ManageContent',
    (_) => const HomeSlidersScreen(),
  ),
  AdminArea(
    '/widget-zones',
    'Widget zones',
    Icons.widgets_outlined,
    NavGroup.content,
    'ManageContent',
    (_) => const WidgetZonesScreen(),
  ),
  AdminArea(
    '/topics',
    'Topics',
    Icons.article_outlined,
    NavGroup.content,
    'ManageContent',
    (_) => const TopicsScreen(),
  ),
  AdminArea(
    '/templates',
    'Message templates',
    Icons.mark_email_read_outlined,
    NavGroup.content,
    'ManageMessageTemplates',
    (_) => const MessageTemplatesScreen(),
  ),
  AdminArea(
    '/mobile-config',
    'Configuration',
    Icons.phonelink_setup_outlined,
    NavGroup.mobileApi,
    'ManageMobileApiConfiguration',
    (_) => const MobileConfigScreen(),
  ),
  AdminArea(
    '/languages',
    'Languages',
    Icons.translate,
    NavGroup.mobileApi,
    'ManageMobileApiConfiguration',
    (_) => const LanguagesScreen(),
  ),
  AdminArea(
    '/mobile-devices',
    'Mobile devices',
    Icons.smartphone_outlined,
    NavGroup.mobileApi,
    'ManageMobileDevices',
    (_) => const MobileDevicesScreen(),
  ),
  AdminArea(
    '/push',
    'Push notifications',
    Icons.campaign_outlined,
    NavGroup.mobileApi,
    'ManagePush',
    (_) => const PushScreen(),
  ),
  AdminArea(
    '/shipping',
    'Shipping',
    Icons.local_shipping_outlined,
    NavGroup.store,
    'ManageShipping',
    (_) => const ShippingScreen(),
  ),
  AdminArea(
    '/directory',
    'Districts & cities',
    Icons.map_outlined,
    NavGroup.store,
    'ManageDirectory',
    (_) => const DirectoryScreen(),
  ),
  AdminArea(
    '/settings',
    'Store settings',
    Icons.settings_outlined,
    NavGroup.settings,
    'ManageSettings',
    (_) => const SettingsScreen(),
  ),
  AdminArea(
    '/address-settings',
    'Address settings',
    Icons.home_work_outlined,
    NavGroup.settings,
    'ManageSettings',
    (_) => const AddressSettingsScreen(),
  ),
  AdminArea(
    '/push-settings',
    'Push settings',
    Icons.notifications_active_outlined,
    NavGroup.settings,
    'ManageSettings',
    (_) => const PushSettingsScreen(),
  ),
  AdminArea(
    '/emails',
    'Message queue',
    Icons.outbox_outlined,
    NavGroup.system,
    'ManageMessageQueue',
    (_) => const MessageQueueScreen(),
  ),
  AdminArea(
    '/activity',
    'Activity log',
    Icons.history,
    NavGroup.system,
    'ManageActivityLog',
    (_) => const ActivityLogScreen(),
  ),
  AdminArea(
    '/maintenance',
    'Maintenance',
    Icons.build_outlined,
    NavGroup.system,
    'ManageMaintenance',
    (_) => const MaintenanceScreen(),
  ),
  AdminArea(
    '/system',
    'System management',
    Icons.storage_outlined,
    NavGroup.system,
    'system.jobs.read',
    (_) => const SystemScreen(),
  ),
];

/// The four areas pinned to the bottom bar on phones.
const primaryPaths = ['/dashboard', '/orders', '/products', '/customers'];

/// The areas still open to an account the server has refused [denied] for.
List<AdminArea> allowedAreas(Set<String> denied) => [
  for (final a in adminAreas)
    if (!denied.contains(a.permission)) a,
];

/// The area a path belongs to (`/orders/5` belongs to `/orders`), if any.
AdminArea? areaForPath(String location) {
  for (final a in adminAreas) {
    if (location == a.path || location.startsWith('${a.path}/')) return a;
  }
  return null;
}
