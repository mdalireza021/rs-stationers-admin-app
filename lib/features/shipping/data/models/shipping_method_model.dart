import '../../domain/entities/shipping_method.dart';

class ShippingMethodModel extends ShippingMethod {
  const ShippingMethodModel({
    required super.shippingMethodId,
    required super.name,
    required super.description,
    required super.displayOrder,
    required super.active,
  });

  factory ShippingMethodModel.fromJson(Map<String, dynamic> j) =>
      ShippingMethodModel(
        shippingMethodId: (j['shippingMethodId'] as num).toInt(),
        name: j['name'] as String,
        description: j['description'] as String?,
        displayOrder: (j['displayOrder'] as num).toInt(),
        active: j['active'] as bool? ?? false,
      );
}
