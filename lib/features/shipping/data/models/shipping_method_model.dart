import '../../../../core/format.dart';
import '../../domain/entities/shipping_district.dart';
import '../../domain/entities/shipping_method.dart';

ShippingMethod shippingMethodFromJson(Map<String, dynamic> j) => ShippingMethod(
  shippingMethodId: (j['shippingMethodId'] as num).toInt(),
  name: j['name'] as String,
  description: j['description'] as String?,
  displayOrder: (j['displayOrder'] as num).toInt(),
  active: j['active'] as bool? ?? false,
  charge: (j['charge'] as num).toDouble(),
  priceVersion: (j['priceVersion'] as num).toInt(),
  districtCount: (j['districtCount'] as num?)?.toInt() ?? 0,
  archived: j['archived'] as bool? ?? false,
  archivedAt: parseDate(j['archivedAt']),
);

PriceChange priceChangeFromJson(Map<String, dynamic> j) => PriceChange(
  priceVersion: (j['priceVersion'] as num).toInt(),
  previousCharge: (j['previousCharge'] as num?)?.toDouble(),
  charge: (j['charge'] as num).toDouble(),
  changedByCustomerId: (j['changedByCustomerId'] as num?)?.toInt(),
  createdAt: parseDate(j['createdAt']),
);

ShippingDistrict shippingDistrictFromJson(Map<String, dynamic> j) =>
    ShippingDistrict(
      districtId: (j['districtId'] as num).toInt(),
      name: j['name'] as String,
      published: j['published'] as bool? ?? false,
      shippingMethodId: (j['shippingMethodId'] as num?)?.toInt(),
      shippingMethodName: j['shippingMethodName'] as String?,
      charge: (j['charge'] as num?)?.toDouble(),
    );

/// All four fields, always: the server gives a field left out its default.
Map<String, dynamic> shippingMethodInputToJson(ShippingMethodInput i) => {
  'name': i.name.trim(),
  'description': (i.description?.trim().isEmpty ?? true)
      ? null
      : i.description!.trim(),
  'displayOrder': i.displayOrder,
  'active': i.active,
};
