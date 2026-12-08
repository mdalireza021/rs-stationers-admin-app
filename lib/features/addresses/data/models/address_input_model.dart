import '../../domain/entities/address_input.dart';
import '../../domain/entities/address_settings.dart';

String? _text(String? v) {
  final t = v?.trim();
  return t == null || t.isEmpty ? null : t;
}

/// The address body of `POST`/`PUT .../addresses` and of an order's address
/// edit.
///
/// Fields [settings] hide are left out (the server would not save them), and
/// the server refuses unknown fields, so `countryId`, `firstName`,
/// `lastName` and `area` are never sent. [withDefault] is false for orders,
/// where `isDefaultAddress` has no effect.
Map<String, dynamic> addressInputToJson(
  AddressInput a,
  AddressSettings settings, {
  bool withDefault = true,
}) => {
  if (withDefault) 'isDefaultAddress': a.isDefaultAddress,
  'addressType': a.addressType.code,
  'fullName': a.fullName.trim(),
  if (settings.addressEmailEnabled) 'email': _text(a.email),
  if (settings.addressPhoneEnabled) 'phone': _text(a.phone),
  'districtId': a.districtId,
  // Null, never 0, when the district has no cities.
  'cityId': a.cityId,
  'streetAddress': _text(a.streetAddress),
  if (settings.addressZipEnabled) 'zipPostalCode': _text(a.zipPostalCode),
};
