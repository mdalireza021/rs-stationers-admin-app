/// One delivery charge of a method: the default (no district), a whole
/// district (no area) or one area of a district.
class ShippingRate {
  const ShippingRate({
    required this.shippingRateId,
    required this.shippingMethodId,
    required this.districtId,
    required this.cityId,
    required this.rate,
  });

  final int shippingRateId;
  final int shippingMethodId;
  final int? districtId;

  /// The area (called city in the admin API).
  final int? cityId;

  /// Taka.
  final double rate;

  bool get isDefault => districtId == null;
  bool get isDistrict => districtId != null && cityId == null;
  bool get isArea => cityId != null;
}

/// Where a charge comes from, most specific first.
enum ChargeSource { area, district, defaultRate, none }

/// The charge a customer pays for a place, and where it comes from.
class EffectiveCharge {
  const EffectiveCharge(this.source, [this.rate]);
  final ChargeSource source;

  /// Null when [source] is [ChargeSource.none]: the method does not deliver.
  final double? rate;
}

/// Answer of the "one charge for many districts" call.
class DistrictRatesResult {
  const DistrictRatesResult({
    required this.rates,
    required this.removedAreaRates,
  });
  final List<ShippingRate> rates;
  final int removedAreaRates;
}

/// Every charge of one method, looked up by place. The customer pays the
/// area's charge, else the district's, else the default; with none of them
/// the method does not deliver there.
class ChargeTable {
  ChargeTable(Iterable<ShippingRate> rates) {
    for (final r in rates) {
      if (r.isDefault) {
        defaultRate = r;
      } else if (r.isArea) {
        _areas[(r.districtId!, r.cityId!)] = r;
        _areaCount.update(r.districtId!, (n) => n + 1, ifAbsent: () => 1);
      } else {
        _districts[r.districtId!] = r;
      }
    }
  }

  ShippingRate? defaultRate;
  final _districts = <int, ShippingRate>{};
  final _areas = <(int, int), ShippingRate>{};
  final _areaCount = <int, int>{};

  ShippingRate? districtRate(int districtId) => _districts[districtId];

  ShippingRate? areaRate(int districtId, int cityId) =>
      _areas[(districtId, cityId)];

  /// How many areas of [districtId] have a charge of their own.
  int areaRateCount(int districtId) => _areaCount[districtId] ?? 0;

  /// The charge for [districtId], or for one area of it.
  EffectiveCharge effective(int districtId, [int? cityId]) {
    final area = cityId == null ? null : areaRate(districtId, cityId);
    if (area != null) return EffectiveCharge(ChargeSource.area, area.rate);
    final district = districtRate(districtId);
    if (district != null) {
      return EffectiveCharge(ChargeSource.district, district.rate);
    }
    final d = defaultRate;
    if (d != null) return EffectiveCharge(ChargeSource.defaultRate, d.rate);
    return const EffectiveCharge(ChargeSource.none);
  }
}
