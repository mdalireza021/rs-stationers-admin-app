class StoreSettings {
  const StoreSettings({
    required this.orderMinimumSubtotal,
    required this.freeShippingOverAmount,
    required this.anonymousCheckoutAllowed,
    required this.codAdditionalFee,
  });

  /// The server's bounds for every amount, in taka.
  static const double minAmount = 0;
  static const double maxAmount = 10000000;

  /// 0 means no minimum.
  final double orderMinimumSubtotal;

  /// Null means free delivery is off. 0 makes every delivery free.
  final double? freeShippingOverAmount;
  final bool anonymousCheckoutAllowed;

  /// 0 means no fee.
  final double codAdditionalFee;
}
