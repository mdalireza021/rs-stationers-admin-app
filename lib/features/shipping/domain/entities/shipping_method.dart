class ShippingMethod {
  const ShippingMethod({
    required this.shippingMethodId,
    required this.name,
    required this.description,
    required this.displayOrder,
    required this.active,
  });

  final int shippingMethodId;
  final String name;
  final String? description;
  final int displayOrder;
  final bool active;
}
