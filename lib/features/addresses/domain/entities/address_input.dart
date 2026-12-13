/// The kind of place an address is (`addressType`).
enum AddressType {
  home(1, 'Home'),
  office(2, 'Office'),
  other(3, 'Other');

  const AddressType(this.code, this.label);
  final int code;
  final String label;

  /// Unknown codes read as [other].
  static AddressType fromCode(int? code) =>
      values.firstWhere((t) => t.code == code, orElse: () => other);
}

/// The body of an address the admin adds or replaces: a customer's address,
/// or an order's shipping or billing address.
class AddressInput {
  const AddressInput({
    this.isDefaultAddress = false,
    this.addressType = AddressType.home,
    required this.fullName,
    this.email,
    this.phone,
    required this.districtId,
    this.cityId,
    this.streetAddress,
    this.zipPostalCode,
  });

  final bool isDefaultAddress;
  final AddressType addressType;
  final String fullName;
  final String? email;
  final String? phone;
  final int? districtId;

  /// Null when the district has no cities.
  final int? cityId;
  final String? streetAddress;
  final String? zipPostalCode;

  AddressInput copyWith({bool? isDefaultAddress}) => AddressInput(
    isDefaultAddress: isDefaultAddress ?? this.isDefaultAddress,
    addressType: addressType,
    fullName: fullName,
    email: email,
    phone: phone,
    districtId: districtId,
    cityId: cityId,
    streetAddress: streetAddress,
    zipPostalCode: zipPostalCode,
  );

  List<Object?> get _props => [
    isDefaultAddress,
    addressType,
    fullName,
    email,
    phone,
    districtId,
    cityId,
    streetAddress,
    zipPostalCode,
  ];

  @override
  bool operator ==(Object other) {
    if (other is! AddressInput) return false;
    final a = _props, b = other._props;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_props);
}
