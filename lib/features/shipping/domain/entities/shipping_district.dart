/// A district and the one shipping method that delivers there, if any.
class ShippingDistrict {
  const ShippingDistrict({
    required this.districtId,
    required this.name,
    required this.published,
    this.shippingMethodId,
    this.shippingMethodName,
    this.charge,
  });

  final int districtId;
  final String name;
  final bool published;
  final int? shippingMethodId;
  final String? shippingMethodName;
  final double? charge;

  /// Without a method, customers there cannot check out.
  bool get mapped => shippingMethodId != null;
}
