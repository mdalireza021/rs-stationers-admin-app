/// Every API path the app calls, relative to `AppConfig.baseUrl`.
abstract final class Endpoints {
  // Auth
  static const login = '/customer/login';

  // Reports
  static const dashboard = '/admin/reports/dashboard';

  // Catalog: products, variants, prices, inventory, categories and brands.
  static const catalog = '/admin/catalog';
  static const catalogBrands = '$catalog/brands';
  static const catalogCategories = '$catalog/categories';
  static const catalogAttributes = '$catalog/attributes';
  static const catalogProducts = '$catalog/products';
  static String catalogProduct(int id) => '$catalogProducts/$id';
  static String catalogVariants(int productId) =>
      '${catalogProduct(productId)}/variants';
  static String catalogVariant(int productId, int variantId) =>
      '${catalogVariants(productId)}/$variantId';
  static const inventory = '$catalog/inventory';
  static const reservations = '$catalog/reservations';

  // Orders
  static const orders = '/admin/orders';
  static String order(int id) => '$orders/$id';
  static String orderAction(int id, String action) => '${order(id)}/$action';
  static String orderNotes(int id) => '${order(id)}/notes';
  static String orderAddresses(int id) => '${order(id)}/addresses';
  static String orderItems(int id) => '${order(id)}/items';
  static String orderInvoice(int id) => '${order(id)}/invoice';
  static const ordersExport = '$orders/export';

  // Coupons
  static const coupons = '/admin/coupons';
  static String coupon(String id) => '$coupons/$id';
  static String couponStatus(String id) => '${coupon(id)}/status';
  static String couponRedemptions(String id) => '${coupon(id)}/redemptions';
  static String couponStatistics(String id) => '${coupon(id)}/statistics';

  // Customers and sales
  static const customers = '/admin/customers';
  static String customer(int id) => '$customers/$id';
  static String customerAddresses(int id) => '${customer(id)}/addresses';
  static String customerAddress(int id, int addressId) =>
      '${customerAddresses(id)}/$addressId';
  static const customersExport = '$customers/export';
  static const shoppingCarts = '/admin/shopping-carts';

  // Content and messaging
  static const topics = '/admin/topics';
  static const homeSliders = '/admin/home-sliders';
  static String homeSlider(int id) => '$homeSliders/$id';
  static const widgetZones = '/admin/widget-zones';
  static const widgetZonesOrder = '$widgetZones/order';
  static String widgetZone(int id) => '$widgetZones/$id';
  static String widgetZoneStatus(int id) => '${widgetZone(id)}/status';
  static String widgetZoneProducts(int id) => '${widgetZone(id)}/products';
  static String widgetZoneProductsOrder(int id) =>
      '${widgetZoneProducts(id)}/order';
  static String widgetZoneCandidates(int id) =>
      '${widgetZone(id)}/product-candidates';
  static String widgetZoneProduct(int id, int productId) =>
      '${widgetZoneProducts(id)}/$productId';
  static String widgetZoneProductPosition(int id, int productId) =>
      '${widgetZoneProduct(id, productId)}/position';
  static const emails = '/admin/emails';
  static const messageTemplates = '/admin/message-templates';

  // Languages and translations
  static const languages = '/admin/languages';
  static String language(int id) => '$languages/$id';
  static String languageStatus(int id) => '${language(id)}/status';
  static String languageDefault(int id) => '${language(id)}/default';
  static String languageBulkResources(int id) => '${language(id)}/resources';
  static const languageResources = '/admin/language-resources';
  static String languageResource(int id) => '$languageResources/$id';
  static const translations = '/admin/translations';
  static const translationsMissing = '$translations/missing';

  // Mobile app
  static const mobileDevices = '/admin/mobile-devices';
  static String mobileDevice(int id) => '$mobileDevices/$id';
  static const firebaseServiceAccount = '/admin/firebase-service-account';

  // Push notifications
  static const pushItemTypes = '/admin/push/item-types';
  static const pushEventTemplates = '/admin/push/event-templates';
  static String pushEventTemplate(String event) =>
      '$pushEventTemplates/${Uri.encodeComponent(event)}';
  static const pushTemplates = '/admin/push/templates';
  static String pushTemplate(int id) => '$pushTemplates/$id';
  static const pushAudience = '/admin/push/audience';
  static const pushSend = '/admin/push/send';
  static String pushContinue(int id) => '/admin/push/$id/continue';
  static const pushHistory = '/admin/push/history';

  // Pictures
  static const pictures = '/admin/pictures';

  // Configuration
  static const settings = '/admin/settings';
  static const appLandingSettings = '$settings/app-landing';
  static const storefrontSettings = '$settings/storefront';
  static const addressSettings = '$settings/address';
  static const pushSettings = '$settings/push';
  static const shippingMethods = '/admin/shipping/methods';
  static String shippingMethod(int id) => '$shippingMethods/$id';
  static String shippingMethodStatus(int id) => '${shippingMethod(id)}/status';
  static String shippingMethodCharge(int id) => '${shippingMethod(id)}/charge';
  static String shippingPriceHistory(int id) =>
      '${shippingMethod(id)}/price-history';
  static String shippingMethodDistricts(int id) =>
      '${shippingMethod(id)}/districts';

  /// Every district with the shipping method it belongs to.
  static const shippingDistricts = '/admin/shipping/districts';
  static String shippingDistrict(int districtId) =>
      '$shippingDistricts/$districtId';
  static const districts = '/admin/directory/districts';
  static String district(int districtId) => '$districts/$districtId';
  static String districtCities(int districtId) =>
      '$districts/$districtId/cities';
  static String city(int cityId) => '/admin/directory/cities/$cityId';

  /// CSV of districts and their areas: POST a file to add places, GET to download every one.
  static const directoryImport = '/admin/directory/import';
  static const directoryExport = '/admin/directory/export';

  // System
  static const activityLog = '/admin/activity-log';
  static String activityLogEntry(int id) => '$activityLog/$id';
  static const systemInfo = '/admin/maintenance/system-info';

  // System management (development environment only)
  static const system = '/admin/system';
  static const systemOverview = '$system/overview';
  static const systemJobs = '$system/jobs';
  static String systemJob(int id) => '$systemJobs/$id';
  static const systemBackups = '$system/database/backups';
  static String systemBackup(int id) => '$systemBackups/$id';
  static String systemBackupStatus(int id) => '${systemBackup(id)}/status';
  static String systemBackupDownload(int id) => '${systemBackup(id)}/download';
  static const systemRecoveryPoints = '$system/database/recovery-points';
  static String systemRecoveryPoint(String id) => '$systemRecoveryPoints/$id';
  static const systemRestore = '$system/database/restore';
  static const systemRestoreUploadUrl = '$systemRestore/upload-url';
  static const systemRestoreValidate = '$systemRestore/validate';
  static String systemRestoreJob(int id) => '$systemRestore/$id';
  static const systemApplicationStatus = '$system/application/status';
  static const systemRedeploy = '$system/application/redeploy';
  static const systemDeployments = '$system/application/deployments';
  static const systemHealth = '$system/application/health';
}
