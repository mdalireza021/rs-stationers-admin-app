import '../../../addresses/domain/entities/address_input.dart';

/// One address of a customer's address book.
class CustomerAddress {
  const CustomerAddress({
    required this.addressId,
    required this.isDefaultAddress,
    required this.addressType,
    required this.fullName,
    required this.streetAddress,
    required this.email,
    required this.phone,
    required this.districtId,
    required this.cityId,
    required this.zipPostalCode,
    required this.createdAt,
  });

  final int addressId;
  final bool isDefaultAddress;
  final AddressType addressType;
  final String fullName;

  /// Null when the store does not require it.
  final String? streetAddress;
  final String? email;

  /// Null when the store hides or does not require it.
  final String? phone;
  final int? districtId;
  final int? cityId;
  final String? zipPostalCode;
  final DateTime? createdAt;

  AddressInput toInput() => AddressInput(
    isDefaultAddress: isDefaultAddress,
    addressType: addressType,
    fullName: fullName,
    email: email,
    phone: phone,
    districtId: districtId,
    cityId: cityId,
    streetAddress: streetAddress,
    zipPostalCode: zipPostalCode,
  );
}
