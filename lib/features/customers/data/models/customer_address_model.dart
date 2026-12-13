import '../../../../core/format.dart';
import '../../../addresses/domain/entities/address_input.dart';
import '../../domain/entities/customer_address.dart';

String? _s(Map<String, dynamic> j, String k) {
  final v = j[k] as String?;
  return v == null || v.trim().isEmpty ? null : v.trim();
}

CustomerAddress customerAddressFromJson(Map<String, dynamic> j) =>
    CustomerAddress(
      addressId: (j['addressId'] as num).toInt(),
      isDefaultAddress: j['isDefaultAddress'] as bool? ?? false,
      addressType: AddressType.fromCode((j['addressType'] as num?)?.toInt()),
      fullName: _s(j, 'fullName') ?? '',
      streetAddress: _s(j, 'streetAddress'),
      email: _s(j, 'email'),
      phone: _s(j, 'phone'),
      districtId: (j['districtId'] as num?)?.toInt(),
      cityId: (j['cityId'] as num?)?.toInt(),
      zipPostalCode: _s(j, 'zipPostalCode'),
      createdAt: parseDate(j['createdAt']),
    );
