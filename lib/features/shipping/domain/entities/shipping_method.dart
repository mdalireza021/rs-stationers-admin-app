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

  ShippingMethodInput get input => ShippingMethodInput(
    name: name,
    description: description,
    displayOrder: displayOrder,
    active: active,
  );
}

/// What the admin enters for a shipping method.
class ShippingMethodInput {
  const ShippingMethodInput({
    required this.name,
    this.description,
    this.displayOrder = 0,
    this.active = true,
  });

  final String name;
  final String? description;
  final int displayOrder;

  /// Inactive methods are not offered to customers.
  final bool active;
}
