/// A way of delivering with one charge, offered in the districts assigned to it.
class ShippingMethod {
  const ShippingMethod({
    required this.shippingMethodId,
    required this.name,
    required this.description,
    required this.displayOrder,
    required this.active,
    required this.charge,
    required this.priceVersion,
    required this.districtCount,
    this.archived = false,
    this.archivedAt,
  });

  final int shippingMethodId;
  final String name;
  final String? description;
  final int displayOrder;

  /// While false, customers in its districts cannot check out.
  final bool active;

  /// Taka. 0 delivers free.
  final double charge;

  /// Goes up by one each time [charge] changes.
  final int priceVersion;
  final int districtCount;

  /// Permanent: an archived method cannot be edited or reactivated.
  final bool archived;
  final DateTime? archivedAt;

  ShippingMethodInput get input => ShippingMethodInput(
    name: name,
    description: description,
    displayOrder: displayOrder,
    active: active,
  );
}

/// What the admin enters for a shipping method. The charge is not part of it:
/// it is set on creation and then changed on its own.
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
  final bool active;
}

/// One entry of a method's price history.
class PriceChange {
  const PriceChange({
    required this.priceVersion,
    required this.previousCharge,
    required this.charge,
    required this.changedByCustomerId,
    required this.createdAt,
  });

  final int priceVersion;

  /// Null for the first charge.
  final double? previousCharge;
  final double charge;

  /// The administrator; null for setup data.
  final int? changedByCustomerId;
  final DateTime? createdAt;
}
