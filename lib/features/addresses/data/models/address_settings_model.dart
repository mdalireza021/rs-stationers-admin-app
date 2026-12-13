import '../../domain/entities/address_settings.dart';

AddressSettings addressSettingsFromJson(Map<String, dynamic> j) {
  const d = AddressSettings.defaults;
  bool b(String k, bool fallback) => j[k] as bool? ?? fallback;
  return AddressSettings(
    addressEmailEnabled: b('addressEmailEnabled', d.addressEmailEnabled),
    addressEmailRequired: b('addressEmailRequired', d.addressEmailRequired),
    addressPhoneEnabled: b('addressPhoneEnabled', d.addressPhoneEnabled),
    addressPhoneRequired: b('addressPhoneRequired', d.addressPhoneRequired),
    addressCountryEnabled: b('addressCountryEnabled', d.addressCountryEnabled),
    addressZipEnabled: b('addressZipEnabled', d.addressZipEnabled),
    addressZipRequired: b('addressZipRequired', d.addressZipRequired),
    addressStreetRequired: b('addressStreetRequired', d.addressStreetRequired),
    addressMaxPerCustomer:
        (j['addressMaxPerCustomer'] as num?)?.toInt() ??
        d.addressMaxPerCustomer,
  );
}

/// All nine settings: the server refuses a partial body.
Map<String, dynamic> addressSettingsToJson(AddressSettings s) => {
  'addressEmailEnabled': s.addressEmailEnabled,
  'addressEmailRequired': s.addressEmailRequired,
  'addressPhoneEnabled': s.addressPhoneEnabled,
  'addressPhoneRequired': s.addressPhoneRequired,
  'addressCountryEnabled': s.addressCountryEnabled,
  'addressZipEnabled': s.addressZipEnabled,
  'addressZipRequired': s.addressZipRequired,
  'addressStreetRequired': s.addressStreetRequired,
  'addressMaxPerCustomer': s.addressMaxPerCustomer,
};
