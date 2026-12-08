import '../../domain/entities/shipping_method.dart';
import '../../domain/entities/shipping_rate.dart';

ShippingRate shippingRateFromJson(Map<String, dynamic> j) => ShippingRate(
  shippingRateId: (j['shippingRateId'] as num).toInt(),
  shippingMethodId: (j['shippingMethodId'] as num).toInt(),
  districtId: (j['districtId'] as num?)?.toInt(),
  cityId: (j['cityId'] as num?)?.toInt(),
  rate: (j['rate'] as num).toDouble(),
);

DistrictRatesResult districtRatesResultFromJson(Map<String, dynamic> j) =>
    DistrictRatesResult(
      rates: [
        for (final e in j['rates'] as List? ?? const [])
          shippingRateFromJson(e as Map<String, dynamic>),
      ],
      removedAreaRates: (j['removedAreaRates'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> shippingMethodInputToJson(ShippingMethodInput i) => {
  'name': i.name.trim(),
  'description': (i.description?.trim().isEmpty ?? true)
      ? null
      : i.description!.trim(),
  'displayOrder': i.displayOrder,
  'active': i.active,
};
