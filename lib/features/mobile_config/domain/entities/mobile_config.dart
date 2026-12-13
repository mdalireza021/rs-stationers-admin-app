/// What the storefront app reads on launch.
class AppLandingConfig {
  const AppLandingConfig({
    required this.showHomepageSlider,
    required this.sliderAutoPlay,
    required this.sliderAutoPlayTimeout,
    required this.showFeaturedProducts,
    required this.showBestsellersOnHomepage,
    required this.showHomepageCategoryProducts,
    required this.showManufacturers,
    required this.allowCustomersToUploadAvatars,
    required this.androidVersion,
    required this.androidForceUpdate,
    required this.playStoreUrl,
    required this.iosVersion,
    required this.iosForceUpdate,
    required this.appStoreUrl,
    required this.logoUrl,
    required this.countryCode,
  });

  final bool showHomepageSlider;
  final bool sliderAutoPlay;
  final int sliderAutoPlayTimeout;
  final bool showFeaturedProducts;
  final bool showBestsellersOnHomepage;
  final bool showHomepageCategoryProducts;
  final bool showManufacturers;

  /// Shows avatar upload and change in the storefront app. Customers can
  /// remove their avatar either way.
  final bool allowCustomersToUploadAvatars;
  final String androidVersion;
  final bool androidForceUpdate;
  final String playStoreUrl;
  final String iosVersion;
  final bool iosForceUpdate;
  final String appStoreUrl;
  final String logoUrl;

  /// Null when the server does not have this setting yet.
  final String? countryCode;
}

/// The store-wide switches the app also reads on launch.
class StoreSwitches {
  const StoreSwitches({
    required this.shoppingCartEnabled,
    required this.wishlistEnabled,
    required this.storeClosed,
    required this.returnPolicy,
  });

  final bool shoppingCartEnabled;
  final bool wishlistEnabled;
  final bool storeClosed;

  /// Shown on every product page. Null hides it; the server refuses an empty
  /// string.
  final String? returnPolicy;
}

class MobileConfig {
  const MobileConfig(this.app, this.store);
  final AppLandingConfig app;

  /// Null when the account may not manage store settings, or, on a save, when
  /// they are to be left as they are.
  final StoreSwitches? store;
}
