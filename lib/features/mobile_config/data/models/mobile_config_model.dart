import '../../domain/entities/mobile_config.dart';

AppLandingConfig appLandingFromJson(Map<String, dynamic> j) => AppLandingConfig(
  showHomepageSlider: j['showHomepageSlider'] as bool,
  sliderAutoPlay: j['sliderAutoPlay'] as bool,
  sliderAutoPlayTimeout: (j['sliderAutoPlayTimeout'] as num).toInt(),
  showFeaturedProducts: j['showFeaturedProducts'] as bool,
  showBestsellersOnHomepage: j['showBestsellersOnHomepage'] as bool,
  showHomepageCategoryProducts: j['showHomepageCategoryProducts'] as bool,
  showManufacturers: j['showManufacturers'] as bool,
  allowCustomersToUploadAvatars:
      j['allowCustomersToUploadAvatars'] as bool? ?? false,
  androidVersion: j['androidVersion'] as String,
  androidForceUpdate: j['androidForceUpdate'] as bool,
  playStoreUrl: j['playStoreUrl'] as String,
  iosVersion: j['iosVersion'] as String,
  iosForceUpdate: j['iosForceUpdate'] as bool,
  appStoreUrl: j['appStoreUrl'] as String,
  logoUrl: j['logoUrl'] as String,
  countryCode: j['countryCode'] as String?,
);

/// Every field the server sent: it rejects partial bodies and unknown fields.
Map<String, dynamic> appLandingToJson(AppLandingConfig c) => {
  'showHomepageSlider': c.showHomepageSlider,
  'sliderAutoPlay': c.sliderAutoPlay,
  'sliderAutoPlayTimeout': c.sliderAutoPlayTimeout,
  'showFeaturedProducts': c.showFeaturedProducts,
  'showBestsellersOnHomepage': c.showBestsellersOnHomepage,
  'showHomepageCategoryProducts': c.showHomepageCategoryProducts,
  'showManufacturers': c.showManufacturers,
  'allowCustomersToUploadAvatars': c.allowCustomersToUploadAvatars,
  'androidVersion': c.androidVersion,
  'androidForceUpdate': c.androidForceUpdate,
  'playStoreUrl': c.playStoreUrl,
  'iosVersion': c.iosVersion,
  'iosForceUpdate': c.iosForceUpdate,
  'appStoreUrl': c.appStoreUrl,
  'logoUrl': c.logoUrl,
  'countryCode': ?c.countryCode,
};

StoreSwitches storeSwitchesFromJson(Map<String, dynamic> j) => StoreSwitches(
  shoppingCartEnabled: j['shoppingCartEnabled'] as bool,
  wishlistEnabled: j['wishlistEnabled'] as bool,
  storeClosed: j['storeClosed'] as bool,
  returnPolicy: j['returnPolicy'] as String?,
);

Map<String, dynamic> storeSwitchesToJson(StoreSwitches s) => {
  'shoppingCartEnabled': s.shoppingCartEnabled,
  'wishlistEnabled': s.wishlistEnabled,
  'storeClosed': s.storeClosed,
  'returnPolicy': s.returnPolicy,
};
