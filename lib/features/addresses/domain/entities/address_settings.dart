/// Which address fields the store shows and requires, and how many addresses
/// a customer may keep (`/admin/settings/address`).
///
/// They apply to the storefront app and to the admin's own address forms.
class AddressSettings {
  const AddressSettings({
    required this.addressEmailEnabled,
    required this.addressEmailRequired,
    required this.addressPhoneEnabled,
    required this.addressPhoneRequired,
    required this.addressCountryEnabled,
    required this.addressZipEnabled,
    required this.addressZipRequired,
    required this.addressStreetRequired,
    required this.addressMaxPerCustomer,
  });

  /// The server's defaults.
  static const defaults = AddressSettings(
    addressEmailEnabled: true,
    addressEmailRequired: false,
    addressPhoneEnabled: true,
    addressPhoneRequired: true,
    addressCountryEnabled: true,
    addressZipEnabled: true,
    addressZipRequired: false,
    addressStreetRequired: true,
    addressMaxPerCustomer: 10,
  );

  static const minPerCustomer = 1;
  static const maxPerCustomer = 50;

  final bool addressEmailEnabled;
  final bool addressEmailRequired;
  final bool addressPhoneEnabled;
  final bool addressPhoneRequired;
  final bool addressCountryEnabled;
  final bool addressZipEnabled;
  final bool addressZipRequired;
  final bool addressStreetRequired;
  final int addressMaxPerCustomer;

  // A field that is not shown is never required.
  bool get requiresEmail => addressEmailEnabled && addressEmailRequired;
  bool get requiresPhone => addressPhoneEnabled && addressPhoneRequired;
  bool get requiresZip => addressZipEnabled && addressZipRequired;

  AddressSettings copyWith({
    bool? addressEmailEnabled,
    bool? addressEmailRequired,
    bool? addressPhoneEnabled,
    bool? addressPhoneRequired,
    bool? addressCountryEnabled,
    bool? addressZipEnabled,
    bool? addressZipRequired,
    bool? addressStreetRequired,
    int? addressMaxPerCustomer,
  }) => AddressSettings(
    addressEmailEnabled: addressEmailEnabled ?? this.addressEmailEnabled,
    addressEmailRequired: addressEmailRequired ?? this.addressEmailRequired,
    addressPhoneEnabled: addressPhoneEnabled ?? this.addressPhoneEnabled,
    addressPhoneRequired: addressPhoneRequired ?? this.addressPhoneRequired,
    addressCountryEnabled: addressCountryEnabled ?? this.addressCountryEnabled,
    addressZipEnabled: addressZipEnabled ?? this.addressZipEnabled,
    addressZipRequired: addressZipRequired ?? this.addressZipRequired,
    addressStreetRequired: addressStreetRequired ?? this.addressStreetRequired,
    addressMaxPerCustomer: addressMaxPerCustomer ?? this.addressMaxPerCustomer,
  );
}
